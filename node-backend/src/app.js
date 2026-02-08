const express = require('express');
const path = require('path');
const dotenv = require('dotenv');
const morgan = require('morgan');
const cors = require('cors');

// Load environment variables (Absolute path)
dotenv.config({ path: path.join(__dirname, '../.env') });

const { connectDB } = require('./data/db');

const app = express();

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: false }));
app.use(cors());
app.use(morgan('dev'));

// Debug Logging Middleware
app.use((req, res, next) => {
    console.log(`[${new Date().toISOString()}] ${req.method} ${req.url}`);
    if (req.body && Object.keys(req.body).length > 0) {
        const safeBody = { ...req.body };
        if (safeBody.password) safeBody.password = '******';
        console.log('Request Body:', JSON.stringify(safeBody));
    }

    const oldJson = res.json;
    res.json = function (data) {
        console.log('Response Body:', JSON.stringify(data));
        return oldJson.apply(res, arguments);
    };
    next();
});

// Route Files
const authRoutes = require('./routes/auth-route');
const studentRoutes = require('./routes/student-route');
const teacherRoutes = require('./routes/teacher-route');
const adminRoutes = require('./routes/admin-route');

// Mount Routes
app.use('/api/auth', authRoutes);
app.use('/api/teachers', authRoutes);
app.use('/api/student', studentRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api', teacherRoutes);

// Root Route
app.get('/', (req, res) => {
    res.json({ message: 'Online Quiz System API (Native Driver) is running...' });
});

// Error Handler
app.use((err, req, res, next) => {
    console.error(err.stack);
    res.status(500).json({ success: false, message: 'Server Error' });
});

const PORT = process.env.PORT || 5000;

// Connect to Database then start server
connectDB().then(() => {
    app.listen(PORT, () => {
        console.log(`Server running in ${process.env.NODE_ENV || 'development'} mode on port ${PORT}`);
    });
});
