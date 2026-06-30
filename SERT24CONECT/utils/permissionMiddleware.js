const checkPermission = (requiredOp) => {
    return (req, res, next) => {
        const userOps = req.user.operations || [];
        // الأدمن يمر دائماً (اختياري)
        if (req.user.role === 'ADMIN') return next();

        if (userOps.includes(requiredOp)) {
            next();
        } else {
            res.status(403).json({ message: `⛔ غير مصرح بتنفيذ: ${requiredOp}` });
        }
    };
};
module.exports = checkPermission;