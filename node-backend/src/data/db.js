const mongodb = require("mongodb");
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../../.env') });

const { MongoClient } = mongodb;

let database;

async function connectDB() {
    try {
        const client = await MongoClient.connect(process.env.MONGODB_URI || "mongodb://localhost:27017");
        database = client.db("online_quiz_system");
        console.log("MongoDB Connected (Native Driver): online_quiz_system");
    } catch (error) {
        console.error("Failed to connect to MongoDB:", error.message);
        process.exit(1);
    }
}

function getDB() {
    if (!database) {
        throw new Error("Database not initialized. Call connectDB first.");
    }
    return database;
}

module.exports = {
    connectDB,
    getDB
};
