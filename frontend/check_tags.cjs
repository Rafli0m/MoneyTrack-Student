const fs = require('fs');
const code = fs.readFileSync('./src/pages/Register.jsx', 'utf8');

// A regex to match tags. We will capture the tag name and if it is closing.
const tagRegex = /<(\/)?([a-zA-Z0-9.-]+)(?:\s+[^>]*)?>/g;
let lines = code.split('\n');
let stack = [];

// Standard self-closing tags to ignore
const selfClosing = new Set(['img', 'input', 'br', 'hr', 'line', 'path', 'polyline', 'rect', 'circle', 'pattern', 'line']);

for (let i = 0; i < lines.length; i++) {
  let line = lines[i];
  // Simple check: remove comments
  line = line.replace(/\{\/\*[\s\S]*?\*\/\}/g, '');
  
  let match;
  while ((match = tagRegex.exec(line)) !== null) {
    const isClosing = !!match[1];
    const tagName = match[2];
    const fullTag = match[0];
    
    if (fullTag.endsWith('/>') || selfClosing.has(tagName.toLowerCase())) {
      continue;
    }
    
    if (isClosing) {
      if (stack.length === 0) {
        console.log(`Line ${i+1}: Extra closing tag </${tagName}>`);
      } else {
        const last = stack.pop();
        if (last.name !== tagName) {
          console.log(`Line ${i+1}: Mismatched tag </${tagName}>. Expected </${last.name}> (opened at line ${last.line})`);
        }
      }
    } else {
      stack.push({ name: tagName, line: i+1 });
    }
  }
}

console.log("Remaining unclosed tags in stack:", stack);
