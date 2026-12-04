const fs = require('fs');
const parser = require('./node_modules/@babel/parser');

const code = fs.readFileSync('./src/pages/Register.jsx', 'utf8');

try {
  parser.parse(code, {
    sourceType: 'module',
    plugins: ['jsx']
  });
  console.log('Successfully parsed!');
} catch (e) {
  console.error('Parse Error:', e.message, 'at line', e.loc ? e.loc.line : 'unknown');
}
