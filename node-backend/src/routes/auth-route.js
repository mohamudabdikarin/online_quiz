const express = require('express');
const router = express.Router();
const { register, login, getMe, forgotPassword, verifyOtp, resetPassword } = require('../controller/auth-controller');
const { protect } = require('../middleware/auth-middleware');

// Public routes
router.post('/register', register);
router.post('/login', login);
router.post('/forgot-password', forgotPassword);
router.post('/verify-otp', verifyOtp);
router.post('/reset-password', resetPassword);

// Protected routes
router.get('/me', protect, getMe);

// Client-side logout handler (optional, mainly for documentation)
router.post('/logout', (req, res) => {
    res.json({ success: true, message: 'Logged out successfully' });
});

module.exports = router;
