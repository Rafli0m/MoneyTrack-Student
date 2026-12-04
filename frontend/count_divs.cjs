const fs = require('fs');
const code = fs.readFileSync('./src/pages/Register.jsx', 'utf8');
const opens = (code.match(/<div/g) || []).length;
const closes = (code.match(/<\/div>/g) || []).length;
console.log(`Opens: ${opens}, Closes: ${closes}`);
