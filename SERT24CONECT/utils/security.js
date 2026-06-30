const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

const hashPassword = async (password) => await bcrypt.hash(password, 10);

const verifyPassword = async (input, stored) => await bcrypt.compare(input, stored);

// توليد التوكن شاملاً الدور والعمليات
const generateToken = (userId, username, role, operations) => {
    return jwt.sign(
        { id: userId, username, role, operations }, 
        process.env.JWT_SECRET, 
        { expiresIn: '8h' }
    );
};

// Middleware: التحقق من صحة التوكن
const authenticateToken = (req, res, next) => {
    const authHeader = req.headers['authorization'];
    const token = authHeader && authHeader.split(' ')[1];
    if (!token) return res.status(401).json({ message: 'Authentication required' });

    jwt.verify(token, process.env.JWT_SECRET, (err, user) => {
        if (err) return res.status(403).json({ message: 'Invalid Token' });
        req.user = user; // { id, username, role, operations } // change now
        next();
    });
};

module.exports = { hashPassword, verifyPassword, generateToken, authenticateToken };