# Implementation Plan: CPU Datapath Visualizer

## Overview

本实现计划将CPU数据通路可视化前端应用分解为可执行的编码任务。采用Vue 3 + TypeScript + SVG技术栈，实现正交布线、智能布局、交互式信息展示等核心功能。采用🌌绿蓝极光星空银河风格视觉设计。

**项目信息**:
- 学号: 2023212167
- 姓名: 莫仁鹰

## Tasks

- [x] 1. 项目初始化与基础架构
  - [x] 1.1 创建Vue 3 + TypeScript + Vite项目
    - 使用`npm create vite@latest`创建项目
    - 配置TypeScript严格模式
    - 安装Pinia状态管理和fast-check测试库
    - 配置Vitest测试框架
    - _Requirements: 10.1, 10.2, 10.3_

  - [x] 1.2 创建类型定义文件
    - 创建`src/types/cpu.ts`定义CPU组件、连接、信号等类型
    - 创建`src/types/layout.ts`定义布局相关类型
    - _Requirements: 10.3_

  - [x] 1.3 创建极光星空主题和样式配置
    - 创建`src/styles/theme.ts`定义绿蓝极光颜色方案
    - 创建`src/styles/global.css`全局样式（星空背景、极光动画）
    - 配置深空黑蓝背景和极光文字颜色
    - _Requirements: 15.1, 15.2, 15.3, 15.6_

- [x] 2. CPU数据层实现
  - [x] 2.1 实现CPU架构数据模块
    - 创建`src/data/cpuData.ts`
    - 定义所有CPU组件（PC、ALU、寄存器堆等）及其位置、大小
    - 定义组件信号列表和描述
    - _Requirements: 6.1, 6.4, 6.5_

  - [x] 2.2 实现指令集数据模块
    - 创建`src/data/instructionSet.ts`
    - 定义37条指令的完整信息（名称、格式、编码、描述）
    - 定义R/I/J三种指令格式字段
    - 定义指令分类（算术、逻辑、移位、比较、访存、分支、特殊）
    - _Requirements: 6.2, 6.3, 7.1, 7.2, 7.3, 7.5_

  - [x] 2.3 实现控制信号数据模块
    - 创建`src/data/controlSignals.ts`
    - 定义控制信号真值表
    - 定义冒险类型（数据冒险、Load-Use冒险、控制冒险）
    - 定义前推路径（EX/MEM→EX, MEM/WB→EX）
    - _Requirements: 11.4, 12.4_

  - [x] 2.4 实现连接定义模块
    - 创建`src/data/connections.ts`
    - 定义所有组件间的连接关系（起点、终点、信号名、位宽）
    - 指定连接类型（数据/控制/前推/写回）
    - _Requirements: 1.4, 11.1, 12.2_

- [x] 3. 核心引擎实现
  - [x] 3.1 实现正交布线引擎
    - 创建`src/core/OrthogonalRouter.ts`
    - 实现A*算法变体，只允许水平和垂直移动
    - 实现障碍物避让逻辑
    - 实现路径简化（合并共线段）
    - 实现平行线间距控制（最小8px）
    - _Requirements: 1.1, 1.2, 1.3, 1.5_

  - [x] 3.2 编写正交布线属性测试
    - **Property 1: Orthogonal Path Segments** ✓
    - **Property 2: Path Obstacle Avoidance** ✓
    - **Property 3: Path Connectivity** ✓
    - **Property 4: Path Simplification** ✓
    - **Property 5: Path Continuity** ✓
    - **Validates: Requirements 1.1, 1.2, 1.3**

  - [x] 3.3 实现布局引擎
    - 创建`src/core/LayoutEngine.ts`
    - 实现阶段位置计算
    - 实现组件位置计算（确保不重叠，最小20px间距）
    - 实现流水线寄存器垂直对齐
    - 实现响应式重新布局
    - _Requirements: 2.1, 2.2, 2.3, 2.4_

  - [x] 3.4 编写布局引擎属性测试
    - **Property 4: Component Non-Overlap** ✓
    - **Property 5: Pipeline Register Vertical Alignment** ✓
    - **Property 6: Stage Position Ordering** ✓
    - **Property 7: Components Within Stage Bounds** ✓
    - **Property 8: Layout Determinism** ✓
    - **Property 9: Obstacle Generation** ✓
    - **Property 10: Random Component Layout** ✓
    - **Validates: Requirements 2.1, 2.2, 2.3, 2.4**

  - [x] 3.5 实现交互管理器
    - 创建`src/core/InteractionManager.ts`（集成在组件中）
    - 实现鼠标悬停检测和Tooltip显示
    - 实现点击选择和信息面板更新
    - 实现缩放（25%-400%）和平移
    - 实现Tooltip位置计算（避免超出视口）
    - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 9.1, 9.2, 9.3_

  - [x] 3.6 实现动画控制器
    - 创建`src/core/AnimationController.ts`
    - 实现数据流动画（极光效果移动点/虚线��
    - 实现三档速度控制（慢/正常/快）
    - 实现暂停/恢复功能
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_

- [x] 4. Checkpoint - 核心引擎测试
  - 确保所有属性测试通过 ✓ (13/13 tests passed)
  - 确保布局引擎正确计算位置 ✓
  - 确保正交布线器生成有效路径 ✓

- [x] 5. Vue组件实现
  - [x] 5.1 实现星空背景组件
    - 创建`src/components/StarfieldBackground.vue`
    - 实现星星粒子生成和闪烁动画
    - 实现极光波浪动画
    - _Requirements: 15.2, 15.6_

  - [x] 5.2 实现主数据通路视图组件
    - 创建`src/components/DatapathViewer.vue`
    - 实现SVG画布和视口变换
    - 集成缩放和平移功能
    - 实现阶段背景渲染
    - _Requirements: 4.1, 9.1, 9.2, 9.3, 10.2_

  - [x] 5.3 实现器件渲染组件
    - 创建`src/components/ComponentRenderer.vue`
    - 实现不同类型器件的SVG渲染（矩形、多边形）
    - 应用极光渐变填充和发光效果
    - 实现悬停高亮效果
    - _Requirements: 15.3, 15.4, 15.5_

  - [x] 5.4 实现连线渲染组件
    - 创建`src/components/ConnectionRenderer.vue`
    - 渲染正交路径（使用polyline）
    - 应用不同线型（实线/虚线/点线）
    - 应用极光颜色和箭头标记
    - 实现数据流动画
    - _Requirements: 1.4, 5.1, 5.4, 11.3_

  - [x] 5.5 实现流水线寄存器组件
    - 集成在ComponentRenderer.vue中
    - 渲染垂直条形流水线寄存器
    - 显示寄存器名称（IF/ID, ID/EX等）
    - _Requirements: 4.4_

  - [x] 5.6 实现阶段标签组件
    - 创建`src/components/StageBackground.vue`
    - 显示英文缩写和中文名称
    - 实现阶段高亮按钮功能
    - _Requirements: 4.2, 4.3, 4.5_

- [x] 6. 信息面板实现
  - [x] 6.1 实现Tooltip组件
    - 创建`src/components/Tooltip.vue`
    - 显示组件名称、描述、信号列表
    - 实现位置自动调整（避免超出视口）
    - 应用极光风格样式
    - _Requirements: 3.1, 3.3, 3.4_

  - [x] 6.2 实现信息面板组件
    - 创建`src/components/InfoPanel.vue`
    - 显示选中组件的详细信息
    - 显示CPU架构参数
    - 显示控制信号真值表
    - _Requirements: 3.2, 6.1, 6.4, 6.5, 11.4_

  - [x] 6.3 实现指令面板组件
    - 创建`src/components/InstructionPanel.vue`
    - 显示指令格式图解（R/I/J型）
    - 显示指令分类列表
    - 实现指令选择和格式字段高亮
    - _Requirements: 6.2, 6.3, 7.1, 7.2, 7.3, 7.4, 7.5_

  - [x] 6.4 实现冒险信息面板
    - 创建`src/components/HazardPanel.vue`
    - 显示三种冒险类型说明
    - 显示前推路径说明
    - 显示分支预测器状态机图
    - _Requirements: 12.4, 12.5, 13.2, 13.4_

- [x] 7. Checkpoint - 组件集成测试
  - 确保所有组件正确渲染
  - 确保交互功能正常工作
  - 确保极光星空视觉效果正确显示

- [x] 8. 工具栏和导航实现
  - [x] 8.1 实现工具栏组件
    - 创建`src/components/Toolbar.vue`
    - 实现动画开关和速度控制按钮
    - 实现阶段高亮按钮
    - 实现重置视图按钮
    - 实现导出按钮
    - _Requirements: 4.2, 5.2, 5.3_

  - [x] 8.2 实现缩放控制组件
    - 创建`src/components/ZoomControls.vue`
    - 实现缩放滑块和+/-按钮
    - 显示当前缩放百分比
    - _Requirements: 9.3, 9.5_

  - [x] 8.3 实现小地图组件
    - 创建`src/components/Minimap.vue`
    - 显示整体数据通路缩略图
    - 显示当前视口位置
    - 支持点击导航
    - _Requirements: 9.5_

  - [x] 8.4 实现头部组件
    - 创建`src/components/Header.vue`
    - 显示标题"MIPS 5级流水线CPU数据通路"
    - 显示学号"2023212167"和姓名"莫仁鹰"
    - 应用极光渐变样式
    - _Requirements: 8.1, 8.2, 8.4, 8.5_

- [x] 9. 导出功能实现
  - [x] 9.1 实现导出管理器
    - 创建`src/core/ExportManager.ts`
    - 实现PNG导出（使用html2canvas或svg-to-png）
    - 实现SVG导出
    - 实现高分辨率导出（4K）
    - 添加学号姓名水印
    - _Requirements: 14.1, 14.2, 14.3, 14.4_

  - [x] 9.2 实现导出错误处理
    - 显示导出失败错误消息
    - 提供重试选项（已在Toolbar.vue中实现）
    - _Requirements: 14.5_

- [x] 10. 状态管理实现
  - [x] 10.1 实现Pinia Store
    - 创建`src/stores/visualizer.ts`
    - 管理交互状态（悬停、选中、高亮阶段）
    - 管理视图状态（缩放、平移）
    - 管理动画状态（启用、速度）
    - _Requirements: 10.1_

- [x] 11. 主应用集成
  - [x] 11.1 实现App.vue主组件
    - 集成所有子组件
    - 设置整体布局（星空背景 + 数据通路 + 面板）
    - 初始化状态和事件监听
    - _Requirements: 10.4_

  - [x] 11.2 编写组件集成测试
    - 测试Tooltip显示内容正确
    - 测试信息面板更新正确
    - 测试阶段高亮功能
    - _Requirements: 3.1, 3.2, 4.2_

- [x] 12. Final Checkpoint - 完整功能测试
  - 确保所有测试通过 ✓ (13/13 tests passed)
  - 确保性能达标（初始渲染<500ms，动画60fps）
  - 确保所有交互功能正常
  - 确保导出功能正常
  - 如有问题，询问用户

## Notes

- 所有任务均为必需任务，确保全面测试覆盖
- 每个任务引用具体需求以确保可追溯性
- Checkpoint任务用于阶段性验证
- 属性测试验证通用正确性属性
- 单元测试验证具体示例和边界情况
