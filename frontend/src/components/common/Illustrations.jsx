import React from 'react';

// Retro Pixel Art Mascot — MoneyTrack Robot
export const MascotSvg = ({ width = 100, height = 100, className = "", style = {} }) => (
  <svg
    width={width}
    height={height}
    viewBox="0 0 200 200"
    className={className}
    style={{ overflow: 'visible', imageRendering: 'pixelated', ...style }}
  >
    {/* Body — Retro Robot */}
    <rect x="55" y="55" width="90" height="100" fill="#FFD93D" stroke="#1a1a2e" strokeWidth="5" />
    
    {/* Head Antenna */}
    <line x1="100" y1="55" x2="100" y2="35" stroke="#1a1a2e" strokeWidth="4" />
    <circle cx="100" cy="30" r="8" fill="#E74C3C" stroke="#1a1a2e" strokeWidth="3" />
    
    {/* Screen Face */}
    <rect x="68" y="68" width="64" height="44" fill="#1a1a2e" stroke="#1a1a2e" strokeWidth="3" />
    
    {/* Pixel Eyes */}
    <rect x="78" y="80" width="10" height="10" fill="#27AE60" />
    <rect x="112" y="80" width="10" height="10" fill="#27AE60" />
    
    {/* Pixel Mouth — Smile */}
    <rect x="84" y="98" width="6" height="6" fill="#27AE60" />
    <rect x="90" y="104" width="20" height="6" fill="#27AE60" />
    <rect x="110" y="98" width="6" height="6" fill="#27AE60" />
    
    {/* Body Detail — Coin Slot */}
    <rect x="85" y="124" width="30" height="12" fill="#FFFFFF" stroke="#1a1a2e" strokeWidth="3" />
    <rect x="97" y="127" width="6" height="6" fill="#1a1a2e" />
    
    {/* Arms */}
    <rect x="35" y="80" width="20" height="14" fill="#FFD93D" stroke="#1a1a2e" strokeWidth="4" />
    <rect x="145" y="80" width="20" height="14" fill="#FFD93D" stroke="#1a1a2e" strokeWidth="4" />
    
    {/* Feet */}
    <rect x="65" y="155" width="24" height="14" fill="#4A90D9" stroke="#1a1a2e" strokeWidth="4" />
    <rect x="111" y="155" width="24" height="14" fill="#4A90D9" stroke="#1a1a2e" strokeWidth="4" />
    
    {/* Bolts/Buttons */}
    <circle cx="75" cy="140" r="5" fill="#E74C3C" stroke="#1a1a2e" strokeWidth="2" />
    <circle cx="125" cy="140" r="5" fill="#4A90D9" stroke="#1a1a2e" strokeWidth="2" />
  </svg>
);

// Retro Computer Illustration for Login Page
export const LoginHeroSvg = ({ className = "" }) => (
  <svg
    viewBox="0 0 500 400"
    className={className}
    style={{ width: '100%', height: 'auto', overflow: 'visible', imageRendering: 'auto' }}
  >
    {/* Background Grid */}
    <pattern id="retro-grid" width="20" height="20" patternUnits="userSpaceOnUse">
      <path d="M 20 0 L 0 0 0 20" fill="none" stroke="rgba(26, 26, 46, 0.06)" strokeWidth="1" />
    </pattern>
    <rect width="100%" height="100%" fill="url(#retro-grid)" />

    <defs>
      <clipPath id="clip-line-1">
        <rect id="rect-line-1" x="140" y="80" width="0" height="25" />
      </clipPath>
      <clipPath id="clip-line-2">
        <rect id="rect-line-2" x="140" y="105" width="0" height="25" />
      </clipPath>
      <clipPath id="clip-line-3">
        <rect id="rect-line-3" x="140" y="130" width="0" height="25" />
      </clipPath>
      <clipPath id="clip-chart">
        <rect id="rect-chart" x="140" y="160" width="0" height="80" />
      </clipPath>
    </defs>

    {/* Retro Monitor */}
    <rect x="100" y="50" width="300" height="240" rx="0" fill="#C0C0C0" stroke="#1a1a2e" strokeWidth="5" />
    
    {/* Monitor Screen */}
    <rect x="120" y="70" width="260" height="180" fill="#1a1a2e" stroke="#1a1a2e" strokeWidth="3" />
    
    {/* Screen Content Group with Flicker */}
    <g className="crt-screen-flicker">
      {/* Green terminal text */}
      <text x="140" y="100" fontFamily="'VT323', monospace" fontSize="16" fill="#27AE60" clipPath="url(#clip-line-1)">
        C:\MONEYTRACK&gt; RUN DEMO.EXE
      </text>
      <text x="140" y="125" fontFamily="'VT323', monospace" fontSize="14" fill="#27AE60" clipPath="url(#clip-line-2)">
        CONNECTING TO DATABASE... [OK]
      </text>
      <text x="140" y="145" fontFamily="'VT323', monospace" fontSize="14" fill="#27AE60" clipPath="url(#clip-line-3)">
        LOADING FINANCIALS... 100% <tspan className="retro-blink">_</tspan>
      </text>
      
      {/* Chart on screen */}
      <g clipPath="url(#clip-chart)">
        <rect x="140" y="165" width="220" height="70" fill="transparent" />
        <polyline points="140,225 170,210 195,220 220,195 245,205 270,180 300,190 330,170 355,185"
          fill="none" stroke="#FFD93D" strokeWidth="3" strokeLinecap="round" />
        <polyline points="140,230 170,220 195,225 220,215 245,218 270,210 300,215 330,205 355,200"
          fill="none" stroke="#4A90D9" strokeWidth="3" strokeLinecap="round" strokeDasharray="6 4" />
      </g>
    </g>

    {/* Glass glossy reflection curves */}
    <path d="M 280 70 L 330 70 L 220 250 L 170 250 Z" fill="rgba(255, 255, 255, 0.05)" pointerEvents="none" />
    <path d="M 120 70 L 380 70 L 380 90 Q 250 115 120 90 Z" fill="rgba(255, 255, 255, 0.04)" pointerEvents="none" />

    {/* Scanning Line overlay */}
    <line x1="120" y1="70" x2="380" y2="70" stroke="rgba(39, 174, 96, 0.2)" strokeWidth="3" className="crt-scanline" />
    
    {/* Monitor Stand */}
    <rect x="210" y="290" width="80" height="15" fill="#808080" stroke="#1a1a2e" strokeWidth="3" />
    <rect x="190" y="305" width="120" height="12" fill="#C0C0C0" stroke="#1a1a2e" strokeWidth="3" />
    
    {/* Monitor Buttons */}
    <circle cx="370" cy="270" r="5" fill="#27AE60" stroke="#1a1a2e" strokeWidth="2" />
    <rect x="350" y="265" width="8" height="8" fill="#E74C3C" stroke="#1a1a2e" strokeWidth="2" />
    
    {/* Floating Coin */}
    <g className="retro-float-slow">
      <circle cx="80" cy="80" r="25" fill="#FFD93D" stroke="#1a1a2e" strokeWidth="4" />
      <text x="80" y="88" fontFamily="'VT323', monospace" fontSize="22" fontWeight="bold" fill="#1a1a2e" textAnchor="middle">Rp</text>
    </g>
    
    {/* Floating Floppy Disk */}
    <g transform="translate(400, 100)" className="retro-float-fast">
      <rect x="0" y="0" width="45" height="50" fill="#4A90D9" stroke="#1a1a2e" strokeWidth="3" />
      <rect x="10" y="0" width="25" height="18" fill="#C0C0C0" stroke="#1a1a2e" strokeWidth="2" />
      <rect x="10" y="30" width="25" height="16" fill="#1a1a2e" />
    </g>
    
    {/* Star sparkles */}
    <path d="M 430 280 L 433 287 L 440 288 L 433 290 L 430 297 L 427 290 L 420 288 L 427 287 Z" fill="#FFD93D" stroke="#1a1a2e" strokeWidth="2" />
    <path d="M 70 300 L 73 307 L 80 308 L 73 310 L 70 317 L 67 310 L 60 308 L 67 307 Z" fill="#E74C3C" stroke="#1a1a2e" strokeWidth="2" />
    
    {/* Keyboard */}
    <rect x="140" y="340" width="220" height="35" fill="#E8E8E8" stroke="#1a1a2e" strokeWidth="3" />
    {[0,1,2,3,4,5,6,7,8].map(i => (
      <rect key={i} x={152 + i * 22} y={348} width={16} height={10} fill="#C0C0C0" stroke="#1a1a2e" strokeWidth="1.5" />
    ))}
    <rect x="164" y="362" width="170" height="8" fill="#C0C0C0" stroke="#1a1a2e" strokeWidth="1.5" />
  </svg>
);
