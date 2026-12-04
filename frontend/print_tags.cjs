const fs = require('fs');
const code = fs.readFileSync('./src/pages/Register.jsx', 'utf8');

let pos = 0;
let stack = [];
let lineNum = 1;

const selfClosing = new Set(['img', 'input', 'br', 'hr', 'line', 'path', 'polyline', 'rect', 'circle', 'pattern', 'line', 'link', 'meta']);

while (pos < code.length) {
  const char = code[pos];
  if (char === '\n') {
    lineNum++;
    pos++;
    continue;
  }
  
  if (code.slice(pos, pos + 4) === '<!--') {
    pos = code.indexOf('-->', pos);
    if (pos === -1) break;
    pos += 3;
    continue;
  }
  if (code.slice(pos, pos + 3) === '{/*') {
    pos = code.indexOf('*/}', pos);
    if (pos === -1) break;
    pos += 3;
    continue;
  }
  
  if (char === '<') {
    const isClosing = code[pos + 1] === '/';
    let startTag = pos;
    let endTag = code.indexOf('>', pos);
    if (endTag === -1) break;
    
    let tagContent = code.slice(startTag, endTag + 1);
    let nameMatch = tagContent.match(/^<\/?([a-zA-Z0-9.:-]+)/);
    if (nameMatch) {
      const tagName = nameMatch[1];
      const isSelfClosing = tagContent.endsWith('/>') || selfClosing.has(tagName.toLowerCase());
      
      if (!isSelfClosing) {
        if (isClosing) {
          const last = stack.pop();
          console.log(`Line ${lineNum}: Pop </${tagName}> (matched ${last ? last.name : 'NONE'} from line ${last ? last.line : 'NONE'})`);
        } else {
          stack.push({ name: tagName, line: lineNum });
          console.log(`Line ${lineNum}: Push <${tagName}>`);
        }
      }
    }
    pos = endTag + 1;
  } else {
    pos++;
  }
}
