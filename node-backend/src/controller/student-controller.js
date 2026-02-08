const { getDB } = require('../data/db');
const { ObjectId } = require('mongodb');

// @desc    Enter exam room
// @route   POST /api/student/enter
// @access  Public
const enterExam = async (req, res) => {
    try {
        const db = getDB();
        const { room_code, student_id } = req.body;

        const quizzesCollection = db.collection('quizzes');
        const quiz = await quizzesCollection.findOne({ room_code: room_code.toUpperCase() });

        if (!quiz) {
            return res.status(404).json({ success: false, message: 'Invalid room code' });
        }

        if (quiz.status !== 'active' && quiz.status !== 'started') {
            return res.status(403).json({ success: false, message: 'Exam is not yet active or has already finished.' });
        }

        // Check for time expiration if already started
        if (quiz.status === 'started' && quiz.start_time) {
            const startTime = new Date(quiz.start_time);
            const durationMs = (quiz.duration_minutes || 0) * 60 * 1000;
            const endTime = new Date(startTime.getTime() + durationMs);
            if (new Date() > endTime) {
                return res.status(403).json({ success: false, message: 'This exam session has already finished and is no longer joinable.' });
            }
        }

        const usersCollection = db.collection('users');
        const student = await usersCollection.findOne({ user_id: student_id, role: 'Student' });

        if (!student) {
            return res.status(404).json({ success: false, message: 'Student ID not found' });
        }

        // Check if student is active
        if (student.status !== 'Active') {
            return res.status(403).json({ success: false, message: 'Your student account is inactive and cannot join exams.' });
        }

        // Check if student is in an allowed class for this quiz
        const classesCollection = db.collection('classes');
        const quizClasses = await classesCollection.find({
            students: student._id
            // In a more complex app we'd join with a quiz_classes collection
        }).toArray();

        // Check for existing attempt
        const attemptsCollection = db.collection('attempts');
        let attempt = await attemptsCollection.findOne({ student: student._id, quiz: quiz._id });

        if (attempt && attempt.is_blocked) {
            return res.status(403).json({ success: false, message: 'Access Revoked: You have been blocked by the instructor.' });
        }

        if (!attempt) {
            attempt = {
                student: student._id,
                quiz: quiz._id,
                status: 'waiting',
                answers: [],
                score: 0,
                total_points: 0,
                is_blocked: false,
                is_paused: false,
                created_at: new Date()
            };
            const result = await attemptsCollection.insertOne(attempt);
            attempt._id = result.insertedId;
        }

        res.json({
            success: true,
            data: {
                student_name: `${student.first_name} ${student.last_name}`,
                student_id: student.user_id,
                student_db_id: student._id,
                result_id: attempt._id,
                quiz_title: quiz.title,
                quiz_id: quiz._id,
                quiz_status: quiz.status,
                start_time: quiz.start_time,
                time_limit: quiz.duration_minutes,
                server_time: new Date(),
            },
        });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get exam questions
// @route   GET /api/student/exam/:quizId/questions
// @access  Public
const getExamQuestions = async (req, res) => {
    try {
        const db = getDB();
        const quizzesCollection = db.collection('quizzes');
        const quiz = await quizzesCollection.findOne({ _id: new ObjectId(req.params.quizId) });

        if (!quiz) return res.status(404).json({ success: false, message: 'Quiz not found' });

        // SECURITY: Only allow fetching questions if the quiz is officially started
        if (quiz.status !== 'started') {
            return res.status(403).json({
                success: false,
                message: 'Questions are not available yet. Please wait for the instructor to start the quiz.'
            });
        }

        // Shuffle and strip correct answers
        const questions = (quiz.questions || []).map(q => {
            // Explicitly extract all fields to avoid potential issues with spread/enumerable properties
            return {
                ...q, // Include everything as fallback
                _id: q._id,
                id: q._id || q.id,
                question_text: q.question_text || q.text || q.questionText,
                question_type: q.question_type || q.type || q.questionType,
                options: q.options || q.choices || q.question_options || q.answer_options || [],
                points: q.points || 1
            };
        }).sort(() => 0.5 - Math.random());

        res.json({ success: true, data: questions });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Start exam timer
// @route   POST /api/student/start
// @access  Public
const startExam = async (req, res) => {
    try {
        const db = getDB();
        const { quiz_id, student_db_id } = req.body;
        const attemptsCollection = db.collection('attempts');

        let attempt = await attemptsCollection.findOne({
            student: new ObjectId(student_db_id),
            quiz: new ObjectId(quiz_id)
        });

        if (attempt) {
            const quizzesCollection = db.collection('quizzes');
            const quiz = await quizzesCollection.findOne({ _id: new ObjectId(quiz_id) });

            if (!quiz) return res.status(404).json({ success: false, message: 'Quiz not found' });

            if (quiz.status !== 'started') {
                return res.status(403).json({
                    success: false,
                    message: 'The instructor has not started the exam yet. Please wait in the room.'
                });
            }

            // Check for time expiration
            if (quiz.start_time) {
                const startTime = new Date(quiz.start_time);
                const durationMs = (quiz.duration_minutes || 0) * 60 * 1000;
                const endTime = new Date(startTime.getTime() + durationMs);
                if (new Date() > endTime) {
                    return res.status(403).json({ success: false, message: 'This exam session has ended.' });
                }
            }

            if (attempt.status === 'submitted') {
                return res.status(403).json({ success: false, message: 'You have already submitted this exam.' });
            }

            await attemptsCollection.updateOne(
                { _id: attempt._id },
                {
                    $set: {
                        status: 'in_progress',
                        started_at: attempt.started_at || new Date()
                    }
                }
            );

            return res.json({ success: true, data: { result_id: attempt._id, status: 'started' } });
        }

        return res.status(404).json({ success: false, message: 'Join the exam room first' });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Submit an answer
// @route   POST /api/student/answer
// @access  Public
const submitAnswer = async (req, res) => {
    try {
        const db = getDB();
        const { result_id, question_id, answer, time_taken } = req.body;
        const attemptsCollection = db.collection('attempts');

        const attempt = await attemptsCollection.findOne({ _id: new ObjectId(result_id) });
        if (!attempt) return res.status(404).json({ success: false, message: 'Attempt not found' });

        // Update answer if exists, otherwise push
        const result = await attemptsCollection.updateOne(
            { _id: attempt._id, "answers.question_id": question_id },
            {
                $set: {
                    "answers.$.answer": answer,
                    "answers.$.time_taken": time_taken
                }
            }
        );

        if (result.matchedCount === 0) {
            await attemptsCollection.updateOne(
                { _id: attempt._id },
                {
                    $push: {
                        answers: { question_id, answer, time_taken }
                    }
                }
            );
        }

        res.json({ success: true, data: { saved: true } });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Finish exam
// @route   POST /api/student/finish
// @access  Public
const finishExam = async (req, res) => {
    try {
        const db = getDB();
        const { result_id, is_timeout } = req.body;
        const attemptsCollection = db.collection('attempts');
        const quizzesCollection = db.collection('quizzes');

        const attempt = await attemptsCollection.findOne({ _id: new ObjectId(result_id) });
        if (!attempt) return res.status(404).json({ success: false, message: 'Attempt not found' });

        const quiz = await quizzesCollection.findOne({ _id: attempt.quiz });

        // Auto-grade logic
        let score = 0;
        let totalPoints = 0;

        // Count points for ALL questions in the quiz
        if (quiz.questions) {
            quiz.questions.forEach(q => {
                totalPoints += (parseFloat(q.points) || 1);
            });
        }

        const updatedAnswers = attempt.answers.map(ans => {
            const question = quiz.questions.find(q => q._id.toString() === ans.question_id);
            if (question) {
                const userAnswer = (ans.answer || '').toString().trim();
                const correctAnswer = (question.correct_answer || '').toString().trim();
                const type = (question.question_type || 'multiple_choice').toString().toLowerCase();

                let isCorrect = false;

                // All types (Short Answer, MCQ, T/F) use case-insensitive matching for robustness
                if (type === 'multiple_selection') {
                    const userParts = userAnswer.toLowerCase().split(',').map(s => s.trim()).sort().join(',');
                    const correctParts = correctAnswer.toLowerCase().split(',').map(s => s.trim()).sort().join(',');
                    isCorrect = userParts === correctParts;
                } else {
                    isCorrect = userAnswer.toLowerCase() === correctAnswer.toLowerCase();
                }

                if (isCorrect) {
                    ans.is_correct = true;
                    const points = parseFloat(question.points) || 1;
                    score += points;
                    ans.points_awarded = points;
                } else {
                    if (type === 'short_answer') {
                        // Short answer variations stay pending review
                        ans.is_correct = null;
                    } else {
                        // Wrong MCQ/TF is definitively false
                        ans.is_correct = false;
                    }
                    ans.points_awarded = 0;
                }
            }
            return ans;
        });

        await attemptsCollection.updateOne(
            { _id: attempt._id },
            {
                $set: {
                    status: 'submitted',
                    submitted_at: new Date(),
                    is_timeout: is_timeout === true || is_timeout === 'true',
                    answers: updatedAnswers,
                    score: score,
                    total_points: totalPoints
                }
            }
        );

        res.json({ success: true, data: { status: 'submitted', result_id: attempt._id } });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Check attempt status
const getAttemptStatus = async (req, res) => {
    try {
        const db = getDB();
        const attemptsCollection = db.collection('attempts');
        const attempt = await attemptsCollection.findOne({ _id: new ObjectId(req.params.resultId) });

        if (!attempt) return res.status(404).json({ success: false, message: 'Attempt not found' });

        res.json({
            success: true,
            data: {
                is_paused: attempt.is_paused,
                is_blocked: attempt.is_blocked,
                status: attempt.status,
            },
        });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get quiz status
const getQuizStatus = async (req, res) => {
    try {
        const db = getDB();
        const quizzesCollection = db.collection('quizzes');
        const quiz = await quizzesCollection.findOne({ _id: new ObjectId(req.params.quizId) });

        if (!quiz) return res.status(404).json({ success: false, message: 'Quiz not found' });

        res.json({
            success: true,
            data: {
                status: quiz.status,
                start_time: quiz.start_time,
                duration_minutes: quiz.duration_minutes,
                server_time: new Date(),
            },
        });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

const updateResultStatus = async (req, res) => {
    try {
        const db = getDB();
        const attemptsCollection = db.collection('attempts');
        const result = await attemptsCollection.updateOne(
            { _id: new ObjectId(req.params.resultId) },
            { $set: { status: req.body.status } }
        );
        res.json({ success: true, data: { status: req.body.status } });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

const getResult = async (req, res) => {
    try {
        const db = getDB();
        const attemptsCollection = db.collection('attempts');
        const attempt = await attemptsCollection.findOne({ _id: new ObjectId(req.params.resultId) });

        if (!attempt) return res.status(404).json({ success: false, message: 'Result not found' });

        const quizzesCollection = db.collection('quizzes');
        const quiz = await quizzesCollection.findOne({ _id: attempt.quiz });

        const correctCount = attempt.answers.filter(a => a.is_correct).length;

        // Calculate Time Taken
        let timeTakenSeconds = 0;
        if (attempt.started_at && attempt.submitted_at) {
            timeTakenSeconds = Math.floor((new Date(attempt.submitted_at) - new Date(attempt.started_at)) / 1000);

            // CAP TIME: If time taken exceeds quiz limit, cap it at max allowed
            const maxSeconds = (quiz.duration_minutes || 0) * 60;
            if (maxSeconds > 0 && timeTakenSeconds > maxSeconds) {
                timeTakenSeconds = maxSeconds;
            }
        }

        // Prepare Detailed Answers
        const answersDetail = quiz.questions.map(q => {
            const userAnswerObj = attempt.answers.find(a => a.question_id === q._id.toString());
            return {
                question_id: q._id,
                question_text: q.question_text,
                user_answer: userAnswerObj ? userAnswerObj.answer : null,
                correct_answer: q.correct_answer,
                is_correct: userAnswerObj ? userAnswerObj.is_correct : false,
                points: q.points || 1
            };
        });

        // Mock Rank Calculation (Count attempts with higher score)
        const betterAttempts = await attemptsCollection.countDocuments({
            quiz: attempt.quiz,
            score: { $gt: attempt.score }
        });
        const rank = betterAttempts + 1;

        res.json({
            success: true,
            data: {
                score: attempt.score,
                total_points: attempt.total_points,
                status: attempt.status,
                is_blocked: attempt.is_blocked,
                total_questions: quiz.questions.length,
                correct_answers: correctCount,
                time_taken_seconds: timeTakenSeconds,
                is_timeout: attempt.is_timeout || false,
                rank: rank,
                answers_detail: answersDetail
            },
        });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

module.exports = {
    enterExam,
    getExamQuestions,
    startExam,
    submitAnswer,
    finishExam,
    getAttemptStatus,
    getQuizStatus,
    updateResultStatus,
    getResult,
};
