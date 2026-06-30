const checkRole = (allowedRoles) => {
    return (req, res, next) => {
        // تم تصحيح Role إلى role (حسب ما يتم إنشاؤه في التوكن)
        if (!req.user || !allowedRoles.includes(req.user.role)) {
            return res.status(403).json({ message: '⛔ صلاحيات الدور غير كافية' });
        }
        next();
    };
};
module.exports = checkRole;