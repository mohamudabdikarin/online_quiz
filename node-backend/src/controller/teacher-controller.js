const { getDB } = require('../data/db');
const { ObjectId } = require('mongodb');

// @desc    Get teacher dashboard stats
// @route   GET /api/teacher/dashboard
// @access  Private (Teacher)
const getDashboard = async (req, res) => {
    try {
        const db = getDB();
        const teacherId = new ObjectId(req.user._id);

        const quizzesCollection = db.collection('quizzes');
        const classesCollection = db.collection('classes');
        const attemptsCollection = db.collection('attempts');

        let totalQuizzes = 0;
        let activeQuizzes = 0;
        let totalStudents = 0;
        let avgScore = 0;

        const query = { $or: [{ teacher: teacherId }, { teacher: teacherId.toString() }] };

        try {
            totalQuizzes = await quizzesCollection.countDocuments(query);
            activeQuizzes = await quizzesCollection.countDocuments({
                ...query,
                status: { $in: ['active', 'started'] }
            });
        } catch (e) {
            console.error('Error counting quizzes:', e);
        }

        let teacherClasses = [];
        try {
            teacherClasses = await classesCollection.find(query).toArray();
            const studentSet = new Set();
            teacherClasses.forEach(c => {
                if (c.students) {
                    c.students.forEach(s => studentSet.add(s.toString()));
                }
            });
            totalStudents = studentSet.size;
        } catch (e) {
            console.error('Error getting students:', e);
        }

        try {
            const quizIds = (await quizzesCollection.find(query, { projection: { _id: 1 } }).toArray()).map(q => q._id);

            if (quizIds.length > 0) {
                const resultStats = await attemptsCollection.aggregate([
                    { $match: { quiz: { $in: quizIds }, status: 'graded' } },
                    {
                        $group: {
                            _id: null,
                            avgScore: { $avg: { $min: [{ $divide: ["$score", { $cond: [{ $eq: ["$total_points", 0] }, 1, "$total_points"] }] }, 1] } }
                        }
                    }
                ]).toArray();

                avgScore = resultStats.length > 0 ? Math.round(resultStats[0].avgScore * 100) : 0;
            }
        } catch (e) {
            console.error('Error calculating avg score:', e);
        }

        let recentQuizzes = [];
        try {
            recentQuizzes = await quizzesCollection.aggregate([
                { $match: query },
                { $sort: { created_at: -1 } },
                { $limit: 5 },
                {
                    $lookup: {
                        from: 'subjects',
                        localField: 'subject',
                        foreignField: '_id',
                        as: 'subject_info'
                    }
                },
                { $unwind: { path: '$subject_info', preserveNullAndEmptyArrays: true } },
                {
                    $lookup: {
                        from: 'classes',
                        localField: 'assigned_classes',
                        foreignField: '_id',
                        as: 'class_info'
                    }
                },
                {
                    $lookup: {
                        from: 'attempts',
                        localField: '_id',
                        foreignField: 'quiz',
                        as: 'result_stats'
                    }
                },
                {
                    $addFields: {
                        class_name: { $ifNull: [{ $arrayElemAt: ['$class_info.name', 0] }, 'No Class'] },
                        student_count: {
                            $reduce: {
                                input: '$class_info.students',
                                initialValue: 0,
                                in: { $add: ['$$value', { $size: { $ifNull: ['$$this', []] } }] }
                            }
                        },
                        total_joined: { $size: '$result_stats' },
                        total_submissions: {
                            $size: {
                                $filter: {
                                    input: '$result_stats',
                                    as: 'r',
                                    cond: { $in: ['$$r.status', ['submitted', 'completed', 'graded']] }
                                }
                            }
                        },
                        last_submission_at: { $max: '$result_stats.submitted_at' }
                    }
                },
                {
                    $project: {
                        class_info: 0,
                        result_stats: 0
                    }
                }
            ]).toArray();
        } catch (e) {
            console.error('Error getting recent quizzes:', e);
        }

        res.json({
            success: true,
            data: {
                stats: {
                    total_quizzes: totalQuizzes,
                    active_quizzes: activeQuizzes,
                    total_students: totalStudents,
                    avg_score: avgScore
                },
                recent_quizzes: recentQuizzes,
            },
        });
    } catch (error) {
        console.error('Dashboard Error:', error);
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Create a new quiz
// @route   POST /api/quizzes
// @access  Private (Teacher)
const createQuiz = async (req, res) => {
    try {
        const db = getDB();
        const { title, description, subject, duration_minutes, room_code, questions, assigned_classes } = req.body;

        const quizzesCollection = db.collection('quizzes');

        let finalRoomCode = room_code;
        if (finalRoomCode) {
            const existing = await quizzesCollection.findOne({ room_code: finalRoomCode.toUpperCase() });
            if (existing) {
                return res.status(400).json({ success: false, message: 'Room code already in use' });
            }
            finalRoomCode = finalRoomCode.toUpperCase();
        } else {
            // Generate unique code
            let isUnique = false;
            while (!isUnique) {
                finalRoomCode = Math.random().toString(36).substring(2, 8).toUpperCase();
                const existing = await quizzesCollection.findOne({ room_code: finalRoomCode });
                if (!existing) isUnique = true;
            }
        }

        const newQuiz = {
            title,
            description,
            subject: subject ? new ObjectId(subject) : null,
            duration_minutes: parseInt(duration_minutes) || 30,
            room_code: finalRoomCode,
            teacher: new ObjectId(req.user._id),
            questions: (questions || []).map(q => ({
                ...q,
                _id: new ObjectId()
            })),
            assigned_classes: (assigned_classes || []).map(cid => new ObjectId(cid)),
            status: 'draft',
            created_at: new Date()
        };

        const result = await quizzesCollection.insertOne(newQuiz);

        res.status(201).json({ success: true, data: { ...newQuiz, id: result.insertedId, _id: result.insertedId } });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get all quizzes for a teacher
// @route   GET /api/quizzes
// @access  Private (Teacher)
const getQuizzes = async (req, res) => {
    try {
        const db = getDB();
        const teacherId = new ObjectId(req.user._id);

        const quizzesCollection = db.collection('quizzes');
        const quizzes = await quizzesCollection.aggregate([
            { $match: { teacher: teacherId } },
            { $sort: { created_at: -1 } },
            {
                $lookup: {
                    from: 'subjects',
                    localField: 'subject',
                    foreignField: '_id',
                    as: 'subject_info'
                }
            },
            { $unwind: { path: '$subject_info', preserveNullAndEmptyArrays: true } },
            {
                $lookup: {
                    from: 'classes',
                    localField: 'assigned_classes',
                    foreignField: '_id',
                    as: 'class_info'
                }
            },
            {
                $lookup: {
                    from: 'attempts',
                    localField: '_id',
                    foreignField: 'quiz',
                    as: 'result_stats'
                }
            },
            {
                $addFields: {
                    student_count: {
                        $reduce: {
                            input: '$class_info.students',
                            initialValue: 0,
                            in: { $add: ['$$value', { $size: { $ifNull: ['$$this', []] } }] }
                        }
                    },
                    total_joined: { $size: '$result_stats' },
                    total_submissions: {
                        $size: {
                            $filter: {
                                input: '$result_stats',
                                as: 'r',
                                cond: { $in: ['$$r.status', ['submitted', 'completed', 'graded']] }
                            }
                        }
                    },
                    last_submission_at: { $max: '$result_stats.submitted_at' },
                    graded_submissions: {
                        $size: {
                            $filter: {
                                input: '$result_stats',
                                as: 'r',
                                cond: { $in: ['$$r.status', ['completed', 'graded']] }
                            }
                        }
                    }
                }
            },
            {
                $project: {
                    class_info: 0,
                    result_stats: 0
                }
            }
        ]).toArray();

        // Dynamically calculate status for the UI
        const now = new Date();
        const processedQuizzes = quizzes.map(quiz => {
            let status = quiz.status;


            // 2. ACTIVE (Waiting Room): If students joined but not finished/started
            // ONLY promote to active if it's currently draft or inactive AND there are students who haven't finished
            if ((status === 'inactive' || status === 'draft') && quiz.total_joined > 0) {
                // If everyone who joined is finished AND we haven't started, don't promote to active
                const waitingStudents = quiz.total_joined - (quiz.total_submissions || 0);
                if (waitingStudents > 0) {
                    status = 'active';
                }
            }

            // 3. LIVE: Check time expiration for started quizzes
            if (status === 'started' && quiz.start_time) {
                const startTime = new Date(quiz.start_time);
                const durationMs = (quiz.duration_minutes || 0) * 60 * 1000;
                const endTime = new Date(startTime.getTime() + durationMs);
                if (now > endTime) {
                    status = 'finished';
                }
            }

            // 4. FALLBACK: If status is 'active' but time is deep in the past (sanity check)
            // This handles cases where a quiz was left as 'active' but never 'started' officially
            // or other edge cases. For now, the above logic is sufficient.
            return {
                ...quiz,
                id: quiz._id,
                status // Overwrite with dynamic status
            };
        });

        res.json({ success: true, data: processedQuizzes });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get all classes for a teacher
// @route   GET /api/classes
// @access  Private (Teacher)
const getClasses = async (req, res) => {
    try {
        const db = getDB();
        const teacherId = new ObjectId(req.user._id);
        console.log(`[DEBUG] getClasses - Req User ID Type: ${typeof req.user._id}, Constructor: ${req.user._id.constructor.name}, Value: ${req.user._id}`);
        console.log(`[DEBUG] getClasses - Using Filter: { teacher: ${teacherId} }`);

        const classesCollection = db.collection('classes');
        const count = await classesCollection.countDocuments({ teacher: teacherId });
        console.log(`[DEBUG] getClasses - Count Documents found: ${count}`);

        const classes = await classesCollection.aggregate([
            { $match: { teacher: teacherId } },
            {
                $project: {
                    id: '$_id',
                    name: 1,
                    section: 1,
                    academic_year: 1,
                    student_count: { $size: { $ifNull: ['$students', []] } }
                }
            }
        ]).toArray();

        res.json({ success: true, data: classes });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get single class details with students
// @route   GET /api/assigned-classes/:id
// @access  Private (Teacher)
const getClassDetails = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const teacherId = new ObjectId(req.user._id);

        const classesCollection = db.collection('classes');

        // Ensure the class belongs to this teacher
        const classDoc = await classesCollection.findOne({
            _id: new ObjectId(id),
            teacher: teacherId
        });

        if (!classDoc) {
            return res.status(404).json({ success: false, message: 'Class not found or not assigned to you' });
        }

        const classDetails = await classesCollection.aggregate([
            { $match: { _id: new ObjectId(id) } },
            {
                $lookup: {
                    from: 'users',
                    let: { studentIds: { $ifNull: ['$students', []] } }, // Handle null students array
                    pipeline: [
                        {
                            $match: {
                                $expr: {
                                    $in: ['$_id', {
                                        $map: {
                                            input: '$$studentIds',
                                            as: 'sid',
                                            in: { $toObjectId: '$$sid' } // Ensure ObjectIds
                                        }
                                    }]
                                }
                            }
                        },
                        { $project: { password: 0 } }
                    ],
                    as: 'student_details'
                }
            },
            {
                $project: {
                    id: '$_id',
                    name: 1,
                    section: 1,
                    academic_year: 1,
                    students: '$student_details'
                }
            }
        ]).toArray();

        if (!classDetails.length) {
            return res.status(404).json({ success: false, message: 'Class not found' });
        }

        res.json({ success: true, data: classDetails[0] });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Export class gradebook as JSON
// @route   GET /api/teacher/classes/:id/export
// @access  Private (Teacher)
const exportClassGradebook = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const teacherId = new ObjectId(req.user._id);

        const classesCollection = db.collection('classes');
        const quizzesCollection = db.collection('quizzes');
        const attemptsCollection = db.collection('attempts');

        // 1. Get Class and Students
        const classDoc = await classesCollection.findOne({
            _id: new ObjectId(id),
            teacher: teacherId
        });

        if (!classDoc) {
            return res.status(404).json({ success: false, message: 'Class not found or not assigned to you' });
        }

        const studentIds = (classDoc.students || []).map(s => new ObjectId(s));
        const students = await db.collection('users').find({
            _id: { $in: studentIds }
        }, { projection: { first_name: 1, last_name: 1, user_id: 1 } }).toArray();

        // 2. Get all quizzes for this class
        const quizzes = await quizzesCollection.find({
            assigned_classes: new ObjectId(id)
        }).sort({ created_at: 1 }).toArray();

        const quizIds = quizzes.map(q => q._id);

        // 3. Get all results for these students and quizzes
        const results = await attemptsCollection.find({
            student: { $in: studentIds },
            quiz: { $in: quizIds }
        }).toArray();

        // 4. Format Gradebook
        const gradebook = students.map(student => {
            const studentResults = {};
            let totalScore = 0;
            let totalPossible = 0;

            quizzes.forEach(quiz => {
                const attempt = results.find(r =>
                    r.student.toString() === student._id.toString() &&
                    r.quiz.toString() === quiz._id.toString()
                );

                if (attempt) {
                    const score = attempt.score || 0;
                    const max = attempt.total_points || 0;
                    studentResults[quiz.title] = `${score}/${max}`;
                    totalScore += score;
                    totalPossible += max;
                } else {
                    studentResults[quiz.title] = '-';
                }
            });

            const avg = totalPossible > 0 ? Math.min(Math.round((totalScore / totalPossible) * 100), 100) : 0;

            return {
                student_id: student.user_id,
                name: `${student.first_name || ''} ${student.last_name || ''}`.trim() || 'Unknown Student',
                ...studentResults,
                average_score: `${avg}%`
            };
        });

        res.json({
            success: true,
            data: {
                class_name: classDoc.name,
                columns: ['Student ID', 'Name', ...quizzes.map(q => q.title), 'Average Score'],
                rows: gradebook
            }
        });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get single quiz details
// @route   GET /api/quizzes/:id
const getQuiz = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const quiz = await db.collection('quizzes').findOne({
            _id: new ObjectId(id),
            teacher: new ObjectId(req.user._id)
        });
        if (!quiz) return res.status(404).json({ success: false, message: 'Quiz not found' });
        res.json({ success: true, data: quiz });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Update a quiz
// @route   PUT /api/quizzes/:id
const updateQuiz = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { title, description, duration_minutes, questions, assigned_classes } = req.body;

        const updateData = {
            title,
            description,
            duration_minutes,
            updated_at: new Date()
        };

        if (questions) updateData.questions = questions;
        if (assigned_classes) updateData.assigned_classes = assigned_classes;

        const result = await db.collection('quizzes').updateOne(
            { _id: new ObjectId(id), teacher: new ObjectId(req.user._id) },
            { $set: updateData }
        );
        if (result.matchedCount === 0) return res.status(404).json({ success: false, message: 'Quiz not found' });
        res.json({ success: true, message: 'Quiz updated' });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Delete a quiz
// @route   DELETE /api/quizzes/:id
const deleteQuiz = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const teacherId = new ObjectId(req.user._id);

        // Delete all attempts related to this quiz
        await db.collection('attempts').deleteMany({ quiz: new ObjectId(id) });

        const result = await db.collection('quizzes').deleteOne({
            _id: new ObjectId(id),
            teacher: teacherId
        });

        if (result.deletedCount === 0) return res.status(404).json({ success: false, message: 'Quiz not found' });
        res.json({ success: true, message: 'Quiz and related results deleted' });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Add a question to a quiz
// @route   POST /api/quizzes/:id/questions
const addQuestion = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const question = { ...req.body, _id: new ObjectId() };
        const result = await db.collection('quizzes').updateOne(
            { _id: new ObjectId(id), teacher: new ObjectId(req.user._id) },
            { $push: { questions: question } }
        );
        if (result.matchedCount === 0) return res.status(404).json({ success: false, message: 'Quiz not found' });
        res.json({ success: true, message: 'Question added', data: question });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Update a question
// @route   POST /api/questions/:id
const updateQuestion = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const updates = req.body;
        const result = await db.collection('quizzes').updateOne(
            { "questions._id": new ObjectId(id), teacher: new ObjectId(req.user._id) },
            { $set: { "questions.$": { ...updates, _id: new ObjectId(id) } } }
        );
        if (result.matchedCount === 0) return res.status(404).json({ success: false, message: 'Question not found' });
        res.json({ success: true, message: 'Question updated' });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Delete a question
// @route   DELETE /api/questions/:id
const deleteQuestion = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const result = await db.collection('quizzes').updateOne(
            { "questions._id": new ObjectId(id), teacher: new ObjectId(req.user._id) },
            { $pull: { questions: { _id: new ObjectId(id) } } }
        );
        if (result.matchedCount === 0) return res.status(404).json({ success: false, message: 'Question not found' });
        res.json({ success: true, message: 'Question deleted' });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get quiz questions
// @route   GET /api/quizzes/:id/questions
const getQuizQuestions = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const quiz = await db.collection('quizzes').findOne({
            _id: new ObjectId(id),
            teacher: new ObjectId(req.user._id)
        }, { projection: { questions: 1 } });
        if (!quiz) return res.status(404).json({ success: false, message: 'Quiz not found' });
        res.json({ success: true, data: quiz.questions || [] });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Set classes for a quiz
// @route   POST /api/quizzes/:id/classes
const setQuizClasses = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { class_ids } = req.body;
        const result = await db.collection('quizzes').updateOne(
            { _id: new ObjectId(id), teacher: new ObjectId(req.user._id) },
            { $set: { assigned_classes: (class_ids || []).map(cid => new ObjectId(cid)) } }
        );
        if (result.matchedCount === 0) return res.status(404).json({ success: false, message: 'Quiz not found' });
        res.json({ success: true, message: 'Classes assigned' });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Set quiz status
// @route   POST /api/quizzes/:id/status
const setQuizStatus = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { status } = req.body;
        console.log(`[setQuizStatus] Quiz ID: ${id}, New Status: ${status}, Teacher: ${req.user._id}`);
        const updateData = { status, updated_at: new Date() };

        if (status === 'started') {
            updateData.start_time = new Date();
        }

        const result = await db.collection('quizzes').updateOne(
            { _id: new ObjectId(id), teacher: new ObjectId(req.user._id) },
            { $set: updateData }
        );
        if (result.matchedCount === 0) return res.status(404).json({ success: false, message: 'Quiz not found' });
        res.json({ success: true, message: 'Status updated' });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get results for a quiz
// @route   GET /api/quizzes/:id/results
const getQuizResults = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const results = await db.collection('attempts').aggregate([
            { $match: { quiz: new ObjectId(id) } },
            {
                $lookup: {
                    from: 'users',
                    localField: 'student',
                    foreignField: '_id',
                    as: 'student_info'
                }
            },
            { $unwind: '$student_info' },
            {
                $project: {
                    _id: 1,
                    result_id: '$_id',
                    student_id: '$student_info.user_id',
                    student_name: { $concat: ['$student_info.first_name', ' ', '$student_info.last_name'] },
                    score: 1,
                    total_points: 1,
                    status: 1,
                    submitted_at: 1,
                    created_at: 1
                }
            },
            { $sort: { submitted_at: -1, created_at: -1 } }
        ]).toArray();
        res.json({ success: true, data: results });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get live monitoring data
// @route   GET /api/quizzes/:id/monitoring
const getLiveProgress = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        console.log(`[getLiveProgress] Fetching for quiz ID: ${id}`);
        const quizId = new ObjectId(id);

        // Get Quiz details
        const quiz = await db.collection('quizzes').findOne({ _id: quizId });
        if (!quiz) {
            console.log(`[getLiveProgress] Quiz not found: ${id}`);
            return res.status(404).json({ success: false, message: 'Quiz not found' });
        }
        console.log(`[getLiveProgress] Found quiz: ${quiz.title}, status: ${quiz.status}`);

        // Get results/attempts with student names
        const results = await db.collection('attempts').aggregate([
            { $match: { quiz: quizId } },
            {
                $lookup: {
                    from: 'users',
                    localField: 'student',
                    foreignField: '_id',
                    as: 'student_info'
                }
            },
            { $unwind: '$student_info' }
        ]).toArray();

        console.log(`[getLiveProgress] Found ${results.length} results for quiz ${id}`);

        // Count stats
        const activeCount = results.filter(r => r.status === 'active' || r.status === 'in_progress' || r.status === 'waiting').length;
        const completedCount = results.filter(r => r.status === 'completed' || r.status === 'submitted' || r.status === 'graded').length;

        // For not_started, we need to know total students in assigned classes
        let totalStudents = 0;
        let className = 'Multiple Classes';

        if (quiz.assigned_classes && quiz.assigned_classes.length > 0) {
            const classes = await db.collection('classes').find({
                _id: { $in: quiz.assigned_classes }
            }).toArray();

            totalStudents = classes.reduce((sum, c) => sum + (c.students ? c.students.length : 0), 0);
            if (classes.length === 1) {
                className = classes[0].name;
            }
        }

        const notStartedCount = Math.max(0, totalStudents - results.length);

        // Map results to student progress objects
        const studentProgress = results.map(r => {
            const totalQ = quiz.questions ? quiz.questions.length : 0;
            let currentStatus = r.status;

            // SANITY CHECK: If quiz hasn't started, student status cannot be 'in_progress'
            if (quiz.status !== 'started' && (currentStatus === 'in_progress' || currentStatus === 'started')) {
                currentStatus = 'waiting';
            }

            return {
                result_id: r._id,
                student_id: r.student_info.user_id,
                student_name: `${r.student_info.first_name} ${r.student_info.last_name}`,
                status: currentStatus,
                answered_count: Array.isArray(r.answers) ? r.answers.length : (r.answers ? Object.keys(r.answers).length : 0),
                total_questions: totalQ,
                is_paused: r.is_paused || false,
                started_at: r.started_at,
                last_activity: r.updated_at || r.started_at
            };
        });

        // Check for dynamic status
        let status = quiz.status;


        // 2. ACTIVE (Waiting Room): If students are in but not started/finished
        if ((status === 'inactive' || status === 'draft') && results.length > 0) {
            const anyoneWaiting = results.some(r => !['completed', 'submitted', 'graded'].includes(r.status));
            if (anyoneWaiting) {
                status = 'active';
            }
        }

        // 3. LIVE: Expiration check
        if (status === 'started' && quiz.start_time) {
            const startTime = new Date(quiz.start_time);
            const durationMs = (quiz.duration_minutes || 0) * 60 * 1000;
            const endTime = new Date(startTime.getTime() + durationMs);
            if (new Date() > endTime) {
                status = 'finished';
            }
        }

        res.json({
            success: true,
            data: {
                quiz_title: quiz.title,
                class_name: className,
                room_code: quiz.room_code || 'N/A',
                remaining_minutes: quiz.duration_minutes,
                status: status, // Dynamic status
                start_time: quiz.start_time,
                stats: {
                    active: activeCount,
                    completed: completedCount,
                    not_started: notStartedCount
                },
                students: studentProgress
            }
        });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Adjust time for a quiz
// @route   POST /api/quizzes/:id/adjust-time
const adjustTime = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { adjustment } = req.body;
        await db.collection('quizzes').updateOne(
            { _id: new ObjectId(id), teacher: new ObjectId(req.user._id) },
            { $inc: { duration_minutes: adjustment } }
        );
        res.json({ success: true, message: 'Time adjusted' });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Control a student attempt
// @route   POST /api/results/:id/control
const controlAttempt = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { action } = req.body;
        // This is a placeholder for actual attempt control logic (pause/resume/terminate)
        res.json({ success: true, message: `Attempt ${action}ed` });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get quizzes for a specific class
// @route   GET /api/classes/:classId/quizzes
const getQuizzesByClass = async (req, res) => {
    try {
        const db = getDB();
        const { classId } = req.params;
        const quizzes = await db.collection('quizzes').find({
            assigned_classes: new ObjectId(classId)
        }).sort({ created_at: -1 }).toArray();
        res.json({ success: true, data: quizzes });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get quiz results for a specific class
// @route   GET /api/classes/:classId/quizzes/:quizId/results
const getClassQuizResults = async (req, res) => {
    try {
        const db = getDB();
        const { classId, quizId } = req.params;
        const results = await db.collection('attempts').find({
            quiz: new ObjectId(quizId),
            class: new ObjectId(classId)
        }).toArray();
        res.json({ success: true, data: results });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get specific student result details
// @route   GET /api/results/:resultId/details
const getStudentResultDetails = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;

        const results = await db.collection('attempts').aggregate([
            { $match: { _id: new ObjectId(id) } },
            {
                $lookup: {
                    from: 'users',
                    localField: 'student',
                    foreignField: '_id',
                    as: 'student_info'
                }
            },
            { $unwind: { path: '$student_info', preserveNullAndEmptyArrays: true } },
            {
                $lookup: {
                    from: 'quizzes',
                    localField: 'quiz',
                    foreignField: '_id',
                    as: 'quiz_info'
                }
            },
            { $unwind: { path: '$quiz_info', preserveNullAndEmptyArrays: true } },
            {
                $project: {
                    _id: 1,
                    student_id: '$student_info.user_id',
                    student_name: {
                        $cond: {
                            if: { $and: ['$student_info.first_name', '$student_info.last_name'] },
                            then: { $concat: ['$student_info.first_name', ' ', '$student_info.last_name'] },
                            else: 'Unknown Student'
                        }
                    },
                    score: 1,
                    total_points: 1,
                    status: 1,
                    is_timeout: 1,
                    submitted_at: 1,
                    created_at: 1,
                    answers: {
                        $map: {
                            input: { $ifNull: ['$answers', []] },
                            as: 'ans',
                            in: {
                                $mergeObjects: [
                                    '$$ans',
                                    {
                                        $let: {
                                            vars: {
                                                matchedQ: {
                                                    $filter: {
                                                        input: { $ifNull: ['$quiz_info.questions', []] },
                                                        as: 'q',
                                                        cond: { $eq: [{ $toString: '$$q._id' }, { $toString: '$$ans.question_id' }] }
                                                    }
                                                }
                                            },
                                            in: { $arrayElemAt: ['$$matchedQ', 0] }
                                        }
                                    }
                                ]
                            }
                        }
                    }
                }
            }
        ]).toArray();

        if (!results.length) return res.status(404).json({ success: false, message: 'Result not found' });
        res.json({ success: true, data: results[0] });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Update student result with manual grades
// @route   POST /api/results/:id/grade
// @access  Private (Teacher)
const gradeStudentResult = async (req, res) => {
    try {
        const db = getDB();
        const { id } = req.params;
        const { grades } = req.body; // Map of questionId -> awardedPoints
        const teacherId = new ObjectId(req.user._id);

        const attemptsCollection = db.collection('attempts');
        const attempt = await attemptsCollection.findOne({
            _id: new ObjectId(id)
        });

        if (!attempt) {
            return res.status(404).json({ success: false, message: 'Result not found' });
        }

        // Verify quiz ownership could be added here, but for now we trust resultId + teacher role

        const quiz = await db.collection('quizzes').findOne({ _id: attempt.quiz });
        const questions = quiz?.questions || [];

        let newScore = 0;
        const updatedAnswers = attempt.answers.map(ans => {
            if (grades[ans.question_id] !== undefined) {
                const question = questions.find(q => q._id.toString() === ans.question_id);
                const maxPoints = question ? (parseFloat(question.points) || 1) : 1;

                let awarded = parseFloat(grades[ans.question_id]);
                // CAP: Ensure awarded points don't exceed max points (prevent > 100% per question)
                if (awarded > maxPoints) awarded = maxPoints;

                ans.points_awarded = awarded;
                ans.is_graded_manually = true;
                // Update correctness based on points: > 0 means it's at least partially correct
                ans.is_correct = awarded > 0;
            }
            newScore += ans.points_awarded || 0;
            return ans;
        });

        await attemptsCollection.updateOne(
            { _id: new ObjectId(id) },
            {
                $set: {
                    answers: updatedAnswers,
                    score: newScore,
                    status: 'graded',
                    graded_at: new Date(),
                    graded_by: teacherId
                }
            }
        );

        res.json({
            success: true,
            message: 'Grades submitted effectively',
            data: { score: newScore, status: 'graded' }
        });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

module.exports = {
    getDashboard,
    createQuiz,
    getQuizzes,
    getClasses,
    getClassDetails,
    getQuiz,
    updateQuiz,
    deleteQuiz,
    addQuestion,
    updateQuestion,
    deleteQuestion,
    getQuizQuestions,
    setQuizClasses,
    setQuizStatus,
    getQuizResults,
    getLiveProgress,
    adjustTime,
    controlAttempt,
    getQuizzesByClass,
    getClassQuizResults,
    getStudentResultDetails,
    gradeStudentResult,
    exportClassGradebook
};
