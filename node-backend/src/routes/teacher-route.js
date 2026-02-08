const express = require('express');
const router = express.Router();
const {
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
} = require('../controller/teacher-controller');
const { protect, authorize } = require('../middleware/auth-middleware');

// Protected routes for teachers
router.use(protect);
router.use(authorize('Teacher', 'Admin'));

router.get('/dashboard', getDashboard);
router.post('/quizzes', createQuiz);
router.get('/quizzes', getQuizzes);
router.get('/quizzes/:id', getQuiz);
router.put('/quizzes/:id', updateQuiz);
router.delete('/quizzes/:id', deleteQuiz);
router.post('/quizzes/:id/status', setQuizStatus);
router.get('/quizzes/:id/questions', getQuizQuestions);
router.post('/quizzes/:id/questions', addQuestion);
router.post('/quizzes/:id/classes', setQuizClasses);
router.get('/quizzes/:id/results', getQuizResults);
router.get('/quizzes/:id/monitoring', getLiveProgress);
router.post('/quizzes/:id/adjust-time', adjustTime);
router.post('/questions/:id', updateQuestion);
router.delete('/questions/:id', deleteQuestion);
router.post('/results/:id/control', controlAttempt);
router.get('/results/:id/details', getStudentResultDetails);
router.post('/results/:id/grade', gradeStudentResult);
router.get('/assigned-classes', getClasses);
router.get('/assigned-classes/:id', getClassDetails);
router.get('/classes/:classId/quizzes', getQuizzesByClass);
router.get('/classes/:classId/quizzes/:quizId/results', getClassQuizResults);
router.get('/classes/:id/export', exportClassGradebook);

module.exports = router;
