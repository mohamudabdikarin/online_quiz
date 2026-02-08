const { getDB } = require('../data/db');
const jwt = require('jsonwebtoken');
const bcrypt = require('bcryptjs');
const { ObjectId } = require('mongodb');

// @desc    Register user
// @route   POST /api/auth/register
// @access  Public
const register = async (req, res) => {
    try {
        const db = getDB();
        const { first_name, last_name, email, password, role, gender } = req.body;

        const usersCollection = db.collection('users');

        // Check if user exists
        const userExists = await usersCollection.findOne({ email });
        if (userExists) {
            return res.status(400).json({ success: false, message: 'User already exists' });
        }

        // Generate a sequential user_id 
        const count = await usersCollection.countDocuments({ role });
        const prefix = role.substring(0, 3).toUpperCase();
        const user_id = `${prefix}-${101 + count}`;

        // Hash password
        const salt = await bcrypt.genSalt(10);
        const hashedPassword = await bcrypt.hash(password, salt);

        const newUser = {
            user_id,
            first_name,
            last_name,
            email,
            password: hashedPassword,
            role,
            gender,
            status: 'Active',
            first_login: true,
            created_at: new Date()
        };

        const result = await usersCollection.insertOne(newUser);

        if (result.acknowledged) {
            res.status(201).json({
                success: true,
                data: {
                    user: {
                        _id: result.insertedId,
                        user_id: user_id,
                        name: `${first_name} ${last_name}`,
                        email: email,
                        role: role,
                    },
                    token: generateToken(result.insertedId),
                },
            });
        }
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Auth user & get token
// @route   POST /api/auth/login
// @access  Public
const login = async (req, res) => {
    try {
        console.log('Login attempt received for email:', req.body.email);
        const db = getDB();
        const { email, password } = req.body; // 'email' field now accepts either email or user_id
        const identifier = email;

        const usersCollection = db.collection('users');
        // Search by email OR user_id
        const user = await usersCollection.findOne({
            $or: [
                { email: identifier },
                { user_id: identifier }
            ]
        });

        if (user && (await bcrypt.compare(password, user.password))) {
            // Check if user is active
            if (user.status !== 'Active') {
                return res.status(403).json({ success: false, message: 'Your account has been deactivated. Please contact the administrator.' });
            }

            const responseData = {
                success: true,
                data: {
                    user: {
                        _id: user._id,
                        user_id: user.user_id,
                        name: `${user.first_name} ${user.last_name}`,
                        email: user.email,
                        role: user.role,
                    },
                    token: generateToken(user._id),
                },
            };
            console.log('Login successful for:', email, 'Sending data:', JSON.stringify(responseData));
            res.json(responseData);
        } else {
            console.log('Login failed for:', email, user ? '(Wrong password)' : '(User not found)');
            res.status(401).json({ success: false, message: 'Invalid email or password' });
        }
    } catch (error) {
        console.error('Login error:', error);
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Get current user profile
// @route   GET /api/auth/me
// @access  Private
const getMe = async (req, res) => {
    try {
        // req.user is populated by protect middleware
        res.json({
            success: true,
            data: {
                user: {
                    _id: req.user._id,
                    user_id: req.user.user_id,
                    name: `${req.user.first_name} ${req.user.last_name}`,
                    email: req.user.email,
                    role: req.user.role,
                }
            }
        });
    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// Generate JWT
const generateToken = (id) => {
    return jwt.sign({ id }, process.env.JWT_SECRET, {
        expiresIn: '30d',
    });
};

// @desc    Forgot Password - Send OTP
// @route   POST /api/auth/forgot-password
// @access  Public
const forgotPassword = async (req, res) => {
    try {
        const db = getDB();
        const { email } = req.body;
        const usersCollection = db.collection('users');
        const resetsCollection = db.collection('password_resets');

        // Check if user exists
        const user = await usersCollection.findOne({ email });
        if (!user) {
            return res.status(404).json({ success: false, message: 'User with this email does not exist' });
        }

        // Generate 6 digit OTP
        const otp = Math.floor(100000 + Math.random() * 900000).toString();
        const expiresAt = new Date(Date.now() + 15 * 60 * 1000); // 15 minutes

        // Delete existing OTPs for this email
        await resetsCollection.deleteMany({ email });

        // Save new OTP
        await resetsCollection.insertOne({
            email,
            otp,
            expires_at: expiresAt,
            created_at: new Date()
        });

        // SIMULATE EMAIL SENDING
        const fs = require('fs');
        const path = require('path');
        const logPath = path.join(__dirname, '../debug_emails.log');
        const logMessage = `[${new Date().toISOString()}] Password Reset OTP for ${email}: ${otp}\n`;

        fs.appendFile(logPath, logMessage, (err) => {
            if (err) console.error('Failed to write OTP to log:', err);
        });

        res.json({ success: true, message: 'OTP sent to your email (Simulated: Check debug_emails.log)' });

    } catch (error) {
        console.error('Forgot Password Error:', error);
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Verify OTP
// @route   POST /api/auth/verify-otp
// @access  Public
const verifyOtp = async (req, res) => {
    try {
        const db = getDB();
        const { email, otp } = req.body;
        const resetsCollection = db.collection('password_resets');

        const record = await resetsCollection.findOne({
            email,
            otp,
            expires_at: { $gt: new Date() }
        });

        if (!record) {
            return res.status(400).json({ success: false, message: 'Invalid or expired OTP' });
        }

        res.json({ success: true, message: 'OTP verified successfully' });

    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

// @desc    Reset Password
// @route   POST /api/auth/reset-password
// @access  Public
const resetPassword = async (req, res) => {
    try {
        const db = getDB();
        const { email, otp, newPassword } = req.body;
        const usersCollection = db.collection('users');
        const resetsCollection = db.collection('password_resets');

        // Verify OTP again just to be safe
        const record = await resetsCollection.findOne({
            email,
            otp,
            expires_at: { $gt: new Date() } // Should technically be valid still
        });

        if (!record) {
            return res.status(400).json({ success: false, message: 'Invalid or expired OTP session' });
        }

        // Hash new password
        const salt = await bcrypt.genSalt(10);
        const hashedPassword = await bcrypt.hash(newPassword, salt);

        // Update user password and set first_login to false (since they just set a new one)
        await usersCollection.updateOne(
            { email },
            { $set: { password: hashedPassword, first_login: false } }
        );

        // Delete OTP record
        await resetsCollection.deleteMany({ email });

        res.json({ success: true, message: 'Password has been reset successfully' });

    } catch (error) {
        res.status(500).json({ success: false, message: error.message });
    }
};

module.exports = {
    register,
    login,
    getMe,
    forgotPassword,
    verifyOtp,
    resetPassword,
};
