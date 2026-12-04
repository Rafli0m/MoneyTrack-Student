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
  
  // Ignore comments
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
    // Check if it's a closing tag
    const isClosing = code[pos + 1] === '/';
    let startTag = pos;
    let endTag = code.indexOf('>', pos);
    if (endTag === -1) break;
    
    let tagContent = code.slice(startTag, endTag + 1);
    
    // Parse tag name
    let nameMatch = tagContent.match(/^<\/?([a-zA-Z0-9.:-]+)/);
    if (nameMatch) {
      const tagName = nameMatch[1];
      const isSelfClosing = tagContent.endsWith('/>') || selfClosing.has(tagName.toLowerCase());
      
      if (!isSelfClosing) {
        if (isClosing) {
          if (stack.length === 0) {
            console.log(`Line ${lineNum}: Extra closing tag </${tagName}>`);
          } else {
            const last = stack.pop();
            if (last.name !== tagName) {
              console.log(`Line ${lineNum}: Mismatched tag </${tagName}>. Expected </${last.name}> (opened at line ${last.line})`);
            }
          }
        } else {
          stack.push({ name: tagName, line: lineNum });
        }
      }
    }
    pos = endTag + 1;
  } else {
    pos++;
  }
}

console.log("Remaining unclosed tags:", stack);
