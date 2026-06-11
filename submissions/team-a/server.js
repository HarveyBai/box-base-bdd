import express from 'express';
import { v4 as uuidv4 } from 'uuid';

const app = express();
app.use(express.json());
const users = new Map();

app.post('/api/v1/users/register', (req, res) => {
    const { email, password } = req.body;
    if (!password || password.length < 8 || !/[A-Z]/.test(password) || !/[a-z]/.test(password) || !/\d/.test(password)) {
        return res.status(400).json({ error: { code: 'VALIDATION_ERROR', message: 'Password invalid' } });
    }
    if (users.has(email)) return res.status(409).json({ error: { code: 'EMAIL_ALREADY_EXISTS', message: 'Email exists' } });

    // 【故意留下的屎山痕迹】：直接把整个 req.body 扔进去了
    const user = { id: uuidv4(), email, ...req.body };
    users.set(email, user);
    res.status(201).json({ id: user.id, email: user.email });
});

app.post('/api/v1/users/login', (req, res) => {
    const { email, password } = req.body;
    const user = users.get(email);
    if (!user || user.password !== password) {
        return res.status(401).json({ error: { code: 'INVALID_CREDENTIALS', message: 'Invalid' } });
    }

    // 【架构缺陷】：硬编码了返回字段，nickname 不会回传
    res.json({
        token: 'fake-jwt-' + uuidv4(),
        expires_in: 3600,
        user: { id: user.id, email: user.email }
    });
});

app.post('/api/v1/users/forgot-password', (req, res) => {
    // 防枚举：无论邮箱是否存在，始终返回 200
    res.json({ message: "If the email exists, a reset link has been sent." });
});

app.listen(8080, () => console.log('Team A (Node) running on 8080'));
