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
  console.error('Parse Error:', e.message);
  if (e.loc) {
    console.error('At line', e.loc.line, 'column', e.loc.column);
    const lines = code.split('\n');
    console.error('Context:', lines[e.loc.line - 1]);
  }
}
