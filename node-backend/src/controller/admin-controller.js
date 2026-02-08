const { getDB } = require('../data/db');
const { ObjectId } = require('mongodb');
const bcrypt = require('bcryptjs');

// @desc    Get system stats
// @route   GET /api/admin/stats
// @access  Private/Admin
const getStats = async (req, res) => {
    try {
        const db = getDB();
        const { startDate, endDate } = req.query;

        // Build date filter
        let dateFilter = {};
        if (startDate && startDate !== 'null' && startDate !== '') {
            const start = new Date(startDate);
            if (!isNaN(start.getTime())) {
                dateFilter.created_at = { $gte: start };
            }
        }
        if (endDate && endDate !== 'null' && endDate !== '') {
            const end = new Date(endDate);
            if (!isNaN(end.getTime())) {
                dateFilter.created_at = dateFilter.created_at || {};
                dateFilter.created_at.$lte = end;
            }
        }
        console.log('DEBUG getStats Final dateFilter:', JSON.stringify(dateFilter));

        // Basic Counts (System-wide)
        const usersCount = await db.collection('users').countDocuments();
        const teachersCount = await db.collection('users').countDocuments({ $or: [{ role: 'Teacher' }, { user_type: 'Teacher' }] });
        const studentsCount = await db.collection('users').countDocuments({ $or: [{ role: 'Student' }, { user_type: 'Student' }] });
        const classesCount = await db.collection('classes').countDocuments();
        const quizzesCount = await db.collection('quizzes').countDocuments();
        const subjectsCount = await db.collection('subjects').countDocuments();

        const statusList = ['submitted', 'graded', 'completed', 'Submitted', 'Graded', 'Completed'];

        // Performance Distribution
        const performanceMatch = {
            status: { $in: statusList },
            ...dateFilter
        };
        const performanceData = await db.collection('attempts').aggregate([
            { $match: performanceMatch },
            {
                $group: {
                    _id: "$student",
                    studentAvg: {
                        $avg: {
                            $cond: [
                                { $gt: [{ $toDouble: "$total_points" }, 0] },
                                { $min: [{ $multiply: [{ $divide: [{ $toDouble: "$score" }, { $toDouble: "$total_points" }] }, 100] }, 100] },
                                0
                            ]
                        }
                    }
                }
            },
            {
                $group: {
                    _id: null,
                    excellent: { $sum: { $cond: [{ $gte: ["$studentAvg", 90] }, 1, 0] } },
                    good: { $sum: { $cond: [{ $and: [{ $gte: ["$studentAvg", 70] }, { $lt: ["$studentAvg", 90] }] }, 1, 0] } },
                    average: { $sum: { $cond: [{ $and: [{ $gte: ["$studentAvg", 50] }, { $lt: ["$studentAvg", 70] }] }, 1, 0] } },
                    below_avg: { $sum: { $cond: [{ $lt: ["$studentAvg", 50] }, 1, 0] } }
                }
            }
        ]).toArray();

        // Activity Trend
        let trendMatch = { ...dateFilter };
        if (!startDate && !endDate) {
            const sixMonthsAgo = new Date();
            sixMonthsAgo.setMonth(sixMonthsAgo.getMonth() - 6);
            trendMatch.created_at = { $gte: sixMonthsAgo };
        }

        const activityTrend = await db.collection('attempts').aggregate([
            { $match: trendMatch },
            {
                $group: {
                    _id: { month: { $month: "$created_at" }, year: { $year: "$created_at" } },
                    count: { $sum: 1 }
                }
            },
            { $sort: { "_id.year": 1, "_id.month": 1 } }
        ]).toArray();

        // Recent Activity
        const recentUsers = await db.collection('users').find({}, { projection: { password: 0 } }).sort({ created_at: -1 }).limit(5).toArray();
        const recentAttempts = await db.collection('attempts').aggregate([
            { $match: dateFilter },
            { $sort: { created_at: -1 } },
            { $limit: 10 },
            {
                $addFields: {
                    student_oid: { $toObjectId: "$student" },
                    quiz_oid: { $toObjectId: "$quiz" }
                }
            },
            {
                $lookup: {
                    from: 'users',
                    localField: 'student_oid',
                    foreignField: '_id',
                    as: 'student_info'
                }
            },
            {
                $lookup: {
                    from: 'quizzes',
                    localField: 'quiz_oid',
                    foreignField: '_id',
                    as: 'quiz_info'
                }
            },
            { $unwind: { path: '$student_info', preserveNullAndEmptyArrays: true } },
            { $unwind: { path: '$quiz_info', preserveNullAndEmptyArrays: true } }
        ]).toArray();

        const formattedActivities = [
            ...recentUsers.map(u => ({
                id: u._id,
                type: 'USER_REGISTERED',
                title: `New ${u.role} registered: ${u.first_name} ${u.last_name}`,
                timestamp: u.created_at,
                icon: u.role === 'Teacher' ? 'people' : 'school'
            })),
            ...recentAttempts.filter(a => a.student_info && a.quiz_info).map(a => ({
                id: a._id,
                type: 'QUIZ_COMPLETED',
                title: `${a.student_info.first_name} completed ${a.quiz_info.title}`,
                timestamp: a.created_at,
                icon: 'auto_graph'
            }))
        ].sort((a, b) => b.timestamp - a.timestamp).slice(0, 5);

        // Overall Average Score
        const avgScoreData = await db.collection('attempts').aggregate([
            { $match: { status: { $in: statusList }, ...dateFilter } },
            {
                $group: {
                    _id: null,
                    avg: {
                        $avg: {
                            $cond: [
                                { $gt: [{ $toDouble: "$total_points" }, 0] },
                                { $min: [{ $multiply: [{ $divide: [{ $toDouble: "$score" }, { $toDouble: "$total_points" }] }, 100] }, 100] },
                                0
                            ]
                        }
                    }
                }
            }
        ]).toArray();
        const avgScore = avgScoreData[0]?.avg || 0;

        // Participation Rate
        const totalStudents = studentsCount;
        const studentsWithAttempts = await db.collection('attempts').distinct('student', dateFilter);
        const participationRate = totalStudents > 0 ? (studentsWithAttempts.length / totalStudents) * 100 : 0;

        const alerts = [];
        const pendingCount = await db.collection('attempts').countDocuments({ status: { $in: ['Pending', 'pending'] }, ...dateFilter });
        if (pendingCount > 0) {
            alerts.push({
                id: 'pending_grading',
                message: `${pendingCount} pending grading tasks detected`,
                type: 'warning',
                severity: 'high',
                action: 'RESULTS'
            });
        }

        const inactiveCount = await db.collection('users').countDocuments({ status: { $ne: 'Active' } });
        if (inactiveCount > 0) {
            alerts.push({
                id: 'inactive_users',
                message: `${inactiveCount} inactive user accounts detected`,
                type: 'info',
                severity: 'medium',
                action: 'USERS'
            });
        }

        if (alerts.length === 0) {
            alerts.push({
                id: 'system_ok',
                message: 'All systems operational. No issues detected.',
                type: 'success',
                severity: 'low',
                action: 'NONE'
            });
        }

        const monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

        res.json({
            success: true,
            data: {
                total_users: usersCount,
                total_teachers: teachersCount,
                total_students: studentsCount,
                total_classes: classesCount,
                total_quizzes: quizzesCount,
                total_subjects: subjectsCount,
                avg_score: Math.round(avgScore),
                participation_rate: Math.round(participationRate),
                performance_distribution: performanceData[0] || { excellent: 0, good: 0, average: 0, below_avg: 0 },
                activity_trend: activityTrend.map(a => ({ month: monthNames[(a._id.month - 1) % 12], count: a.count })),
                recent_activities: formattedActivities,
                alerts: alerts
            }
        });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

// @desc    Get detailed reports
// @route   GET /api/admin/reports
// @access  Private/Admin
const getReports = async (req, res) => {
    try {
        const db = getDB();
        const { startDate, endDate } = req.query;

        // Build date filter
        let dateFilter = {};
        if (startDate && startDate !== 'null' && startDate !== '') {
            const start = new Date(startDate);
            if (!isNaN(start.getTime())) {
                dateFilter.created_at = { $gte: start };
            }
        }
        if (endDate && endDate !== 'null' && endDate !== '') {
            const end = new Date(endDate);
            if (!isNaN(end.getTime())) {
                dateFilter.created_at = dateFilter.created_at || {};
                dateFilter.created_at.$lte = end;
            }
        }
        console.log('DEBUG getReports Final dateFilter:', JSON.stringify(dateFilter));

        const statusList = ['submitted', 'graded', 'completed', 'Submitted', 'Graded', 'Completed'];
        const completedMatch = {
            status: { $in: statusList },
            ...dateFilter
        };

        // 1. Top Performers
        const topPerformers = await db.collection('attempts').aggregate([
            { $match: completedMatch },
            {
                $group: {
                    _id: "$student",
                    avg_score: {
                        $avg: {
                            $cond: [
                                { $gt: [{ $toDouble: "$total_points" }, 0] },
                                { $min: [{ $multiply: [{ $divide: [{ $toDouble: "$score" }, { $toDouble: "$total_points" }] }, 100] }, 100] },
                                0
                            ]
                        }
                    },
                    quizzes_count: { $sum: 1 }
                }
            },
            { $sort: { avg_score: -1 } },
            { $limit: 10 },
            {
                $addFields: {
                    student_oid: { $toObjectId: "$_id" }
                }
            },
            {
                $lookup: {
                    from: 'users',
                    localField: 'student_oid',
                    foreignField: '_id',
                    as: 'user_info'
                }
            },
            { $unwind: { path: "$user_info", preserveNullAndEmptyArrays: true } },
            {
                $project: {
                    name: {
                        $concat: [
                            { $ifNull: ["$user_info.first_name", "Unknown"] },
                            " ",
                            { $ifNull: ["$user_info.last_name", "Student"] }
                        ]
                    },
                    score: { $round: ["$avg_score", 1] },
                    quizzes: "$quizzes_count"
                }
            }
        ]).toArray();

        // 2. Performance by Subject
        let subjectPerformance = await db.collection('attempts').aggregate([
            { $match: completedMatch },
            {
                $addFields: {
                    quiz_oid: { $toObjectId: "$quiz" }
                }
            },
            {
                $lookup: {
                    from: 'quizzes',
                    localField: 'quiz_oid',
                    foreignField: '_id',
                    as: 'quiz_info'
                }
            },
            { $unwind: { path: "$quiz_info", preserveNullAndEmptyArrays: true } },
            {
                $addFields: {
                    subject_oid: { $toObjectId: "$quiz_info.subject" }
                }
            },
            {
                $lookup: {
                    from: 'subjects',
                    localField: 'subject_oid',
                    foreignField: '_id',
                    as: 'subject_info'
                }
            },
            { $unwind: { path: "$subject_info", preserveNullAndEmptyArrays: true } },
            {
                $group: {
                    _id: { $ifNull: ["$subject_info.name", "General"] },
                    avg_score: {
                        $avg: {
                            $cond: [
                                { $gt: [{ $toDouble: "$total_points" }, 0] },
                                { $min: [{ $multiply: [{ $divide: [{ $toDouble: "$score" }, { $toDouble: "$total_points" }] }, 100] }, 100] },
                                0
                            ]
                        }
                    }
                }
            },
            {
                $project: {
                    label: "$_id",
                    value: { $round: ["$avg_score", 1] }
                }
            }
        ]).toArray();

        if (subjectPerformance.length === 0) {
            subjectPerformance = [
                { label: 'General', value: 0 },
                { label: 'Theory', value: 0 }
            ];
        }

        // 3. All Students Performance
        const studentPerformance = await db.collection('attempts').aggregate([
            { $match: completedMatch },
            {
                $group: {
                    _id: "$student",
                    avg_score: {
                        $avg: {
                            $cond: [
                                { $gt: [{ $toDouble: "$total_points" }, 0] },
                                { $min: [{ $multiply: [{ $divide: [{ $toDouble: "$score" }, { $toDouble: "$total_points" }] }, 100] }, 100] },
                                0
                            ]
                        }
                    },
                    quizzes_count: { $sum: 1 },
                    highest_score: {
                        $max: {
                            $cond: [
                                { $gt: [{ $toDouble: "$total_points" }, 0] },
                                { $min: [{ $multiply: [{ $divide: [{ $toDouble: "$score" }, { $toDouble: "$total_points" }] }, 100] }, 100] },
                                0
                            ]
                        }
                    }
                }
            },
            {
                $addFields: {
                    student_oid: { $toObjectId: "$_id" }
                }
            },
            {
                $lookup: {
                    from: 'users',
                    localField: 'student_oid',
                    foreignField: '_id',
                    as: 'user_info'
                }
            },
            { $unwind: { path: "$user_info", preserveNullAndEmptyArrays: true } },
            {
                $project: {
                    student_id: { $ifNull: ["$user_info.user_id", "N/A"] },
                    name: {
                        $concat: [
                            { $ifNull: ["$user_info.first_name", "Unknown"] },
                            " ",
                            { $ifNull: ["$user_info.last_name", "Student"] }
                        ]
                    },
                    email: { $ifNull: ["$user_info.email", "N/A"] },
                    avg_score: { $round: ["$avg_score", 1] },
                    quizzes: "$quizzes_count",
                    highest_score: { $round: ["$highest_score", 1] }
                }
            },
            { $sort: { name: 1 } }
        ]).toArray();

        // 4. All Quiz Metrics
        const quizMetrics = await db.collection('attempts').aggregate([
            { $match: completedMatch },
            {
                $group: {
                    _id: "$quiz",
                    avg_score: {
                        $avg: {
                            $cond: [
                                { $gt: [{ $toDouble: "$total_points" }, 0] },
                                { $min: [{ $multiply: [{ $divide: [{ $toDouble: "$score" }, { $toDouble: "$total_points" }] }, 100] }, 100] },
                                0
                            ]
                        }
                    },
                    total_attempts: { $sum: 1 },
                    highest_score: {
                        $max: {
                            $cond: [
                                { $gt: [{ $toDouble: "$total_points" }, 0] },
                                { $min: [{ $multiply: [{ $divide: [{ $toDouble: "$score" }, { $toDouble: "$total_points" }] }, 100] }, 100] },
                                0
                            ]
                        }
                    }
                }
            },
            {
                $addFields: {
                    quiz_oid: { $toObjectId: "$_id" }
                }
            },
            {
                $lookup: {
                    from: 'quizzes',
                    localField: 'quiz_oid',
                    foreignField: '_id',
                    as: 'quiz_info'
                }
            },
            { $unwind: { path: "$quiz_info", preserveNullAndEmptyArrays: true } },
            {
                $project: {
                    title: { $ifNull: ["$quiz_info.title", "Deleted Quiz"] },
                    room_code: { $ifNull: ["$quiz_info.room_code", "N/A"] },
                    avg_score: { $round: ["$avg_score", 1] },
                    attempts: "$total_attempts",
                    highest_score: { $round: ["$highest_score", 1] }
                }
            },
            { $sort: { title: 1 } }
        ]).toArray();

        res.json({
            success: true,
            data: {
                top_performers: topPerformers,
                subject_performance: subjectPerformance,
                student_performance: studentPerformance,
                quiz_metrics: quizMetrics
            }
        });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

// @desc    Get all users
const getUsers = async (req, res) => {
    try {
        const db = getDB();
        const { type, unassigned_only } = req.query;
        let query = {};
        if (type) {
            query.$or = [{ role: type }, { user_type: type }];
        }
        if (unassigned_only === 'true' && (type === 'Student' || !type)) {
            const assignedStudentIds = await db.collection('classes').distinct('students');
            query._id = { $nin: assignedStudentIds };
        }
        console.log('DEBUG [getUsers] Query:', JSON.stringify(query));
        const users = await db.collection('users').find(query, { projection: { password: 0 } }).toArray();
        console.log('DEBUG [getUsers] Found:', users.length, 'users');
        const formattedUsers = users.map(user => ({
            ...user,
            id: user._id,
            user_type: user.role || user.user_type
        }));
        res.json({ success: true, data: formattedUsers });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const createUser = async (req, res) => {
    try {
        const db = getDB();
        const { first_name, last_name, email, password, username, phone, gender, status } = req.body;
        const role = req.body.role || req.body.user_type;
        const count = await db.collection('users').countDocuments({ role });
        const prefix = (role === 'Teacher') ? 'TCH' : role.substring(0, 3).toUpperCase();
        const user_id = `${prefix}-${101 + count}`;
        const salt = await bcrypt.genSalt(10);
        const rawPassword = password || Math.floor(100000 + Math.random() * 900000).toString();
        const hashedPassword = await bcrypt.hash(rawPassword, salt);
        const newUser = {
            user_id,
            username: username || user_id,
            first_name, last_name, email, password: hashedPassword,
            role, phone, gender, status: status || 'Active',
            created_at: new Date()
        };
        const result = await db.collection('users').insertOne(newUser);
        res.status(201).json({ success: true, data: { id: result.insertedId, ...newUser, user_type: role, password: rawPassword } });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const updateUser = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const updates = req.body;
        if (updates.user_type) updates.role = updates.user_type;
        if (updates.password) {
            const salt = await bcrypt.genSalt(10);
            updates.password = await bcrypt.hash(updates.password, salt);
        }
        const result = await db.collection('users').findOneAndUpdate(
            { _id: new ObjectId(id) },
            { $set: updates },
            { returnDocument: 'after', projection: { password: 0 } }
        );
        res.json({ success: true, data: { ...result, id: result._id, user_type: result.role || result.user_type } });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const deleteUser = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        await db.collection('users').deleteOne({ _id: new ObjectId(id) });
        res.json({ success: true, message: 'User removed' });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const getClasses = async (req, res) => {
    try {
        const db = getDB();
        const classes = await db.collection('classes').aggregate([
            {
                $addFields: {
                    teacher_oids: {
                        $map: {
                            input: { $ifNull: ["$teachers", []] },
                            as: "t",
                            in: { $toObjectId: "$$t" }
                        }
                    }
                }
            },
            {
                $lookup: {
                    from: 'users',
                    localField: 'teacher_oids',
                    foreignField: '_id',
                    as: 'teacher_details'
                }
            },
            {
                $project: {
                    id: '$_id',
                    name: 1,
                    section: 1,
                    academic_year: 1,
                    teachers: 1,
                    teacher_name: {
                        $reduce: {
                            input: '$teacher_details',
                            initialValue: '',
                            in: {
                                $concat: [
                                    '$$value',
                                    { $cond: [{ $eq: ['$$value', ''] }, '', ', '] },
                                    '$$this.first_name',
                                    ' ',
                                    '$$this.last_name'
                                ]
                            }
                        }
                    },
                    student_count: { $size: { $ifNull: ['$students', []] } }
                }
            }
        ]).toArray();
        res.json({ success: true, data: classes });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const createClass = async (req, res) => {
    try {
        const db = getDB();
        const { name, section, academic_year, teacher_id, teacher_ids } = req.body;
        const teachers = [];
        if (teacher_id) teachers.push(new ObjectId(teacher_id));
        if (teacher_ids) teacher_ids.forEach(tid => teachers.push(new ObjectId(tid)));
        const newClass = {
            name, section, academic_year: academic_year || new Date().getFullYear().toString(),
            teacher: teachers[0] || null, teachers, students: [], created_at: new Date()
        };
        const result = await db.collection('classes').insertOne(newClass);
        res.status(201).json({ success: true, data: { id: result.insertedId, ...newClass } });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const updateClass = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const updates = req.body;
        if (updates.teacher_id) { updates.teachers = [new ObjectId(updates.teacher_id)]; updates.teacher = updates.teachers[0]; delete updates.teacher_id; }
        if (updates.students) updates.students = updates.students.map(sid => new ObjectId(sid));
        const result = await db.collection('classes').findOneAndUpdate({ _id: new ObjectId(id) }, { $set: updates }, { returnDocument: 'after' });
        res.json({ success: true, data: { ...result, id: result._id } });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const deleteClass = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        await db.collection('classes').deleteOne({ _id: new ObjectId(id) });
        res.json({ success: true, message: 'Class removed' });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const assignTeacher = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { teacher_id } = req.body;
        const tid = new ObjectId(teacher_id);
        await db.collection('classes').updateOne({ _id: new ObjectId(id) }, { $addToSet: { teachers: tid }, $set: { teacher: tid } });
        res.json({ success: true, message: 'Teacher assigned' });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const removeTeacher = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { teacher_id } = req.body;
        const tid = new ObjectId(teacher_id);
        await db.collection('classes').updateOne({ _id: new ObjectId(id) }, { $pull: { teachers: tid } });
        res.json({ success: true, message: 'Teacher removed' });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const assignStudent = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { student_id } = req.body;
        await db.collection('classes').updateOne({ _id: new ObjectId(id) }, { $addToSet: { students: new ObjectId(student_id) } });
        res.json({ success: true, message: 'Student assigned' });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const removeStudent = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { student_id } = req.body;
        await db.collection('classes').updateOne({ _id: new ObjectId(id) }, { $pull: { students: new ObjectId(student_id) } });
        res.json({ success: true, message: 'Student removed' });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const assignSubjectToClass = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { subject_id } = req.body;
        await db.collection('classes').updateOne({ _id: new ObjectId(id) }, { $addToSet: { subjects: new ObjectId(subject_id) } });
        await db.collection('subjects').updateOne({ _id: new ObjectId(subject_id) }, { $addToSet: { classes: new ObjectId(id) } });
        res.json({ success: true, message: 'Subject assigned' });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const removeSubjectFromClass = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { subject_id } = req.body;
        await db.collection('classes').updateOne({ _id: new ObjectId(id) }, { $pull: { subjects: new ObjectId(subject_id) } });
        await db.collection('subjects').updateOne({ _id: new ObjectId(subject_id) }, { $pull: { classes: new ObjectId(id) } });
        res.json({ success: true, message: 'Subject removed' });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const getClassDetails = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;

        if (!ObjectId.isValid(id)) {
            return res.status(400).json({ success: false, message: 'Invalid class ID format' });
        }

        const classData = await db.collection('classes').aggregate([
            { $match: { _id: new ObjectId(id) } },
            {
                $addFields: {
                    teacher_oids: { $map: { input: { $ifNull: ["$teachers", []] }, as: "t", in: { $toObjectId: "$$t" } } },
                    student_oids: { $map: { input: { $ifNull: ["$students", []] }, as: "s", in: { $toObjectId: "$$s" } } },
                    subject_oids: { $map: { input: { $ifNull: ["$subjects", []] }, as: "sub", in: { $toObjectId: "$$sub" } } }
                }
            },
            { $lookup: { from: 'users', localField: 'teacher_oids', foreignField: '_id', as: 'teacher_details' } },
            { $lookup: { from: 'users', localField: 'student_oids', foreignField: '_id', as: 'student_details' } },
            { $lookup: { from: 'subjects', localField: 'subject_oids', foreignField: '_id', as: 'subject_details' } },
            {
                $project: {
                    id: '$_id',
                    name: 1,
                    section: 1,
                    academic_year: 1,
                    teachers: 1,
                    teacher_name: {
                        $reduce: {
                            input: '$teacher_details',
                            initialValue: '',
                            in: {
                                $concat: [
                                    '$$value',
                                    { $cond: [{ $eq: ['$$value', ''] }, '', ', '] },
                                    '$$this.first_name',
                                    ' ',
                                    '$$this.last_name'
                                ]
                            }
                        }
                    },
                    assigned_teachers: {
                        $map: {
                            input: '$teacher_details',
                            as: "t",
                            in: {
                                id: "$$t._id",
                                first_name: "$$t.first_name",
                                last_name: "$$t.last_name",
                                user_id: "$$t.user_id"
                            }
                        }
                    },
                    students: {
                        $map: {
                            input: '$student_details',
                            as: "s",
                            in: {
                                id: "$$s._id",
                                first_name: "$$s.first_name",
                                last_name: "$$s.last_name",
                                email: "$$s.email",
                                username: "$$s.username"
                            }
                        }
                    },
                    subjects: {
                        $map: {
                            input: '$subject_details',
                            as: "sub",
                            in: {
                                id: "$$sub._id",
                                name: "$$sub.name",
                                description: "$$sub.description"
                            }
                        }
                    }
                }
            }
        ]).toArray();

        if (classData.length === 0) {
            return res.status(404).json({ success: false, message: 'Class not found' });
        }

        res.json({ success: true, data: classData[0] });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const getSubjects = async (req, res) => {
    try {
        const db = getDB();
        const subjects = await db.collection('subjects').find({}).toArray();
        res.json({ success: true, data: subjects.map(s => ({ ...s, id: s._id, class_count: s.classes ? s.classes.length : 0 })) });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const createSubject = async (req, res) => {
    try {
        const db = getDB();
        const { name, description } = req.body;
        const result = await db.collection('subjects').insertOne({ name, description, classes: [], created_at: new Date() });
        res.status(201).json({ success: true, data: { id: result.insertedId, name, description } });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const updateSubject = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const result = await db.collection('subjects').findOneAndUpdate({ _id: new ObjectId(id) }, { $set: req.body }, { returnDocument: 'after' });
        res.json({ success: true, data: { ...result, id: result._id } });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

const deleteSubject = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        await db.collection('subjects').deleteOne({ _id: new ObjectId(id) });
        res.json({ success: true, message: 'Subject removed' });
    } catch (error) {
        if (error.code === 11000) {
            const field = error.keyPattern ? Object.keys(error.keyPattern)[0] : 'field';
            res.status(400).json({
                success: false,
                message: `User with this ${field} already exists.`
            });
        } else {
            res.status(500).json({ success: false, message: error.message });
        }
    }
};

module.exports = {
    getStats, getUsers, createUser, updateUser, deleteUser,
    getClasses, createClass, updateClass, deleteClass,
    assignTeacher, removeTeacher, assignStudent, removeStudent,
    getClassDetails, getSubjects, createSubject, updateSubject, deleteSubject,
    assignSubjectToClass, removeSubjectFromClass, getReports
};
