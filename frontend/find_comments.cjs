const fs = require('fs');
const code = fs.readFileSync('./src/pages/Register.jsx', 'utf8');
let pos = 0;
while ((pos = code.indexOf('{/*', pos)) !== -1) {
  let end = code.indexOf('*/}', pos);
  const line = code.slice(0, pos).split('\n').length;
  console.log(`Comment at line ${line}: "${code.slice(pos, pos + 40).replace(/\n/g, ' ')}"`);
  console.log(`Closed at index: ${end}`);
  pos += 3;
}
