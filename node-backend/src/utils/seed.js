const { connectDB, getDB } = require('../data/db');
const { ObjectId } = require('mongodb');
const bcrypt = require('bcryptjs');

const seedData = async () => {
    try {
        await connectDB();
        const db = getDB();
        console.log('MongoDB Connected for full seeding (Native Driver)...');

        // Clear all existing data
        await db.collection('users').deleteMany({});
        await db.collection('subjects').deleteMany({});
        await db.collection('classes').deleteMany({});
        await db.collection('quizzes').deleteMany({});
        await db.collection('attempts').deleteMany({});
        console.log('Cleared all existing collections.');

        // 1. Create Subjects
        const subMathResult = await db.collection('subjects').insertOne({ name: 'Mathematics', description: 'Advanced Calculus' });
        const subScienceResult = await db.collection('subjects').insertOne({ name: 'Science', description: 'Physics and Chemistry' });
        console.log('Subjects Created.');

        // 2. Create sample users (Admin, Teacher and Students)
        const salt = await bcrypt.genSalt(10);
        const password = await bcrypt.hash('password123', salt);

        // ADMIN
        const adminResult = await db.collection('users').insertOne({
            user_id: 'ADM-101',
            first_name: 'System',
            last_name: 'Admin',
            email: 'admin@test.com',
            password: password,
            role: 'Admin',
            status: 'Active',
            created_at: new Date()
        });

        // TEACHER
        const teacherResult = await db.collection('users').insertOne({
            user_id: 'TCH-101',
            first_name: 'Main',
            last_name: 'Teacher',
            email: 'teacher@test.com',
            password: password,
            role: 'Teacher',
            status: 'Active',
            created_at: new Date()
        });

        // STUDENT
        const student1Result = await db.collection('users').insertOne({
            user_id: 'STU-1001',
            first_name: 'John',
            last_name: 'Doe',
            email: 'john@test.com',
            password: password,
            role: 'Student',
            status: 'Active',
            created_at: new Date()
        });

        console.log('Users Created (Admin, Teacher & Student).');

        // 3. Create a Class
        const classAResult = await db.collection('classes').insertOne({
            name: 'Class 10-A',
            teacher: teacherResult.insertedId,
            students: [student1Result.insertedId],
            created_at: new Date()
        });
        console.log('Class Created.');

        // 4. Create a Quiz
        const quizResult = await db.collection('quizzes').insertOne({
            title: 'Chapter 1 Quiz',
            description: 'Test your knowledge on Algebraic equations',
            teacher: teacherResult.insertedId,
            subject: subMathResult.insertedId,
            room_code: 'ALGEBRA2026',
            duration_minutes: 30,
            status: 'active',
            questions: [
                {
                    _id: new ObjectId(),
                    text: 'What is 5 + 5?',
                    options: ['5', '10', '15', '20'],
                    correct_answer: '10',
                    points: 1
                },
                {
                    _id: new ObjectId(),
                    text: 'What is square root of 64?',
                    options: ['6', '7', '8', '9'],
                    correct_answer: '8',
                    points: 1
                }
            ],
            created_at: new Date()
        });
        console.log('Quiz Created.');

        // 5. Create a sample Attempt
        await db.collection('attempts').insertOne({
            student: student1Result.insertedId,
            quiz: quizResult.insertedId,
            status: 'waiting',
            score: 0,
            total_points: 2,
            is_blocked: false,
            is_paused: false,
            answers: [],
            created_at: new Date()
        });
        console.log('Sample Attempt Created.');

        console.log('\nAll data seeded successfully (Native Driver)!');
        console.log('\nADMIN CREDENTIALS:');
        console.log('Email: admin@test.com');
        console.log('Password: password123');

        process.exit();
    } catch (error) {
        console.error(`Error: ${error.message}`);
        process.exit(1);
    }
};

seedData();
