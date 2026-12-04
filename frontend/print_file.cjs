const fs = require('fs');
const code = fs.readFileSync('./src/pages/Register.jsx', 'utf8');
const lines = code.split('\n');
for (let i = 0; i < Math.min(lines.length, 150); i++) {
  console.log(`${i+1}: ${lines[i].replace('\r', '')}`);
}
