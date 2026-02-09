const express = require('express');
const router = express.Router();
const {
    getStats,
    getUsers,
    createUser,
    updateUser,
    deleteUser,
    getClasses,
    createClass,
    updateClass,
    deleteClass,
    assignTeacher,
    removeTeacher,
    assignStudent,
    removeStudent,
    getClassDetails,
    getSubjects,
    createSubject,
    updateSubject,
    deleteSubject,
    assignSubjectToClass,
    removeSubjectFromClass,
    getReports

} = require('../controller/admin-controller');
const { protect, authorize } = require('../middleware/auth-middleware');

// Protected routes for admins
router.use(protect);
router.use(authorize('admin'));

// Stats
router.get('/stats', getStats);
router.get('/reports', getReports);

// User Management
router.get('/users', getUsers);
router.post('/users', createUser);
router.put('/users/:id', updateUser);
router.delete('/users/:id', deleteUser);

// Class Management
router.get('/classes', getClasses);
router.post('/classes', createClass);
router.get('/classes/:id', getClassDetails);
router.put('/classes/:id', updateClass);
router.delete('/classes/:id', deleteClass);
router.post('/classes/:id/assign-teacher', assignTeacher);
router.post('/classes/:id/remove-teacher', removeTeacher);
router.post('/classes/:id/assign-student', assignStudent);
router.post('/classes/:id/remove-student', removeStudent);
router.post('/classes/:id/assign-subject', assignSubjectToClass);
router.post('/classes/:id/remove-subject', removeSubjectFromClass);

// Subject Management
router.get('/subjects', getSubjects);
router.post('/subjects', createSubject);
router.put('/subjects/:id', updateSubject);
router.delete('/subjects/:id', deleteSubject);

module.exports = router;
