const express = require('express');
const router = express.Router();
const {
    enterExam,
    getExamQuestions,
    startExam,
    submitAnswer,
    finishExam,
    getAttemptStatus,
    getQuizStatus,
    updateResultStatus,
    getResult
} = require('../controller/student-controller');

// Matches Flutter's expectation /student/enter
router.post('/enter', enterExam);
// Matches Flutter's expectation /student/start
router.post('/start', startExam);
// Matches Flutter's expectation /student/exam/:quizId/questions
router.get('/exam/:quizId/questions', getExamQuestions);
// Matches Flutter's expectation /student/answer
router.post('/answer', submitAnswer);
// Matches Flutter's expectation /student/finish
router.post('/finish', finishExam);

// Status and results
router.get('/results/:resultId/status_check', getAttemptStatus);
router.get('/quiz/:quizId/status', getQuizStatus);
router.post('/results/:resultId/status', updateResultStatus);
router.get('/results/:resultId', getResult);

module.exports = router;
