// 🌌 绿蓝极光星空银河风格主题配置
// 学号: 2023212167 | 姓名: 莫仁鹰

export const THEME = {
  // 星空银河背景色 - 深邃宇宙黑蓝
  background: {
    primary: '#0a0e1a',
    secondary: '#0d1525',
    tertiary: '#111d2e',
    gradient: 'linear-gradient(135deg, #0a0e1a 0%, #0d1a2d 25%, #0a1628 50%, #061220 75%, #0a0e1a 100%)'
  },
  
  // 极光文字色 - 冰蓝到翠绿渐变
  text: {
    primary: '#e0f7fa',
    secondary: '#80deea',
    accent: '#00e5ff',
    aurora: '#00ffc8',
    star: '#ffffff',
    muted: '#64748b'
  },
  
  // 极光星空器件颜色 - 绿蓝极光渐变系
  components: {
    pc: { 
      fill: 'url(#grad-pc)', 
      stroke: '#48cae4',
      glow: '0 0 20px rgba(0, 180, 216, 0.6)',
      color: '#00b4d8'
    },
    memory: { 
      fill: 'url(#grad-memory)', 
      stroke: '#00b4d8',
      glow: '0 0 20px rgba(0, 119, 182, 0.6)',
      color: '#0077b6'
    },
    'register-file': { 
      fill: 'url(#grad-regfile)', 
      stroke: '#00ffaa',
      glow: '0 0 20px rgba(0, 200, 150, 0.6)',
      color: '#00c896'
    },
    alu: { 
      fill: 'url(#grad-alu)', 
      stroke: '#7df9ff',
      glow: '0 0 25px rgba(0, 217, 255, 0.7)',
      color: '#00d9ff'
    },
    control: { 
      fill: 'url(#grad-control)', 
      stroke: '#7fffd4',
      glow: '0 0 20px rgba(0, 255, 200, 0.6)',
      color: '#00ffc8'
    },
    mux: { 
      fill: 'url(#grad-mux)', 
      stroke: '#64ffda',
      glow: '0 0 15px rgba(0, 229, 204, 0.5)',
      color: '#00e5cc'
    },
    'pipeline-reg': { 
      fill: 'url(#grad-pipe)', 
      stroke: '#22d3ee',
      glow: '0 0 20px rgba(8, 145, 178, 0.6)',
      color: '#0891b2'
    },
    adder: { 
      fill: 'url(#grad-adder)', 
      stroke: '#67e8f9',
      glow: '0 0 15px rgba(6, 182, 212, 0.5)',
      color: '#06b6d4'
    },
    hazard: { 
      fill: 'url(#grad-hazard)', 
      stroke: '#f9a8d4',
      glow: '0 0 20px rgba(244, 114, 182, 0.6)',
      color: '#f472b6'
    },
    forward: { 
      fill: 'url(#grad-forward)', 
      stroke: '#c4b5fd',
      glow: '0 0 20px rgba(167, 139, 250, 0.6)',
      color: '#a78bfa'
    },
    predictor: { 
      fill: 'url(#grad-predictor)', 
      stroke: '#a5b4fc',
      glow: '0 0 20px rgba(129, 140, 248, 0.6)',
      color: '#818cf8'
    },
    extend: { 
      fill: 'url(#grad-extend)', 
      stroke: '#6ee7b7',
      glow: '0 0 15px rgba(52, 211, 153, 0.5)',
      color: '#34d399'
    },
    'sign-extend': { 
      fill: 'url(#grad-extend)', 
      stroke: '#6ee7b7',
      glow: '0 0 15px rgba(52, 211, 153, 0.5)',
      color: '#34d399'
    },
    comparator: { 
      fill: 'url(#grad-alu)', 
      stroke: '#7df9ff',
      glow: '0 0 20px rgba(0, 217, 255, 0.6)',
      color: '#00d9ff'
    },
    shift: { 
      fill: 'url(#grad-adder)', 
      stroke: '#67e8f9',
      glow: '0 0 15px rgba(6, 182, 212, 0.5)',
      color: '#06b6d4'
    }
  },
  
  // 极光连线颜色
  connections: {
    data: '#00e5ff',
    dataMain: '#7df9ff',
    control: '#00ffc8',
    forward: '#a78bfa',
    writeback: '#00ffaa'
  },
  
  // 阶段背景色 - 星云渐变
  stages: {
    IF: { bg: 'rgba(0, 229, 255, 0.06)', border: 'rgba(0, 229, 255, 0.2)' },
    ID: { bg: 'rgba(0, 255, 200, 0.06)', border: 'rgba(0, 255, 200, 0.2)' },
    EX: { bg: 'rgba(0, 217, 255, 0.08)', border: 'rgba(0, 217, 255, 0.25)' },
    MEM: { bg: 'rgba(0, 119, 182, 0.06)', border: 'rgba(0, 119, 182, 0.2)' },
    WB: { bg: 'rgba(0, 255, 170, 0.06)', border: 'rgba(0, 255, 170, 0.2)' }
  },
  
  // 星空特效配置
  effects: {
    starfield: true,
    aurora: true,
    glowIntensity: 0.8,
    particleCount: 120
  }
};

// 布局配置 - 优化间距，让线条不那么密集
export const LAYOUT_CONFIG = {
  canvas: {
    width: 2200,  // 增大画布宽度
    height: 1000, // 增大画布高度
    padding: 50
  },
  
  stages: {
    IF: { width: 280, label: 'IF', labelCN: '取指' },    // 增大阶段宽度
    ID: { width: 420, label: 'ID', labelCN: '译码' },
    EX: { width: 450, label: 'EX', labelCN: '执行' },
    MEM: { width: 320, label: 'MEM', labelCN: '访存' },
    WB: { width: 300, label: 'WB', labelCN: '写回' }
  },
  
  pipelineRegister: {
    width: 40,    // 增大流水线寄存器间距
    height: 550,
    cornerRadius: 4
  },
  
  component: {
    minMargin: 30,  // 增大组件最小间距
    cornerRadius: 8,
    strokeWidth: 2
  },
  
  connection: {
    dataWidth: 2,
    dataMainWidth: 3,
    controlWidth: 1.5,
    forwardWidth: 2,
    gridSize: 10,   // 增大网格尺寸
    minSpacing: 12  // 增大线条最小间距
  },
  
  animation: {
    speeds: {
      slow: 2000,
      normal: 1000,
      fast: 500
    },
    dashArray: '10,5'
  },
  
  zoom: {
    min: 0.25,
    max: 4,
    step: 0.1
  }
};
