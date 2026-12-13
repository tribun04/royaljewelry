export default {
  // Keep the scan limited to application code; asset directories are not
  // needed for Tailwind class detection and may be unreadable on some hosts.
  content: [
    './index.html',
    './src/*.{js,jsx}',
    './src/{components,context,data,lib,pages}/**/*.{js,jsx}'
  ],
  theme: { extend: {
    colors: { ivory: '#f7f4ee', sand: '#eee8dd', ink: '#28251f', gold: '#a9854d', muted: '#81796e' },
    fontFamily: { sans: ['DM Sans', 'sans-serif'], display: ['Playfair Display', 'serif'] },
    boxShadow: { soft: '0 16px 50px rgba(50,42,30,.08)' }
  }},
  plugins: []
}
