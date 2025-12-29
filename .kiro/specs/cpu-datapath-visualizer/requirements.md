# Requirements Document

## Introduction

本项目旨在设计并实现一个专业级的MIPS 5级流水线CPU数据通路可视化前端界面。该界面将采用现代前端技术栈，实现正交直角布线、器件无重叠、鼠标交互显示详细信息等功能，完美展示CPU架构的数据通路、控制信号流、冒险处理机制和分支预测等核心功能。

**项目信息**:
- 学号: 2023212167
- 姓名: 莫仁鹰

## Glossary

- **Visualizer**: CPU数据通路可视化系统，负责渲染和交互的前端应用
- **Component**: CPU架构中的功能单元，如PC、ALU、寄存器堆等
- **Connection**: 器件之间的连线，包括数据线、控制线、前推线等
- **Orthogonal_Router**: 正交布线引擎，确保所有连线为水平或垂直直角转折
- **Tooltip**: 鼠标悬停时显示的详细信息弹窗
- **Stage**: 流水线阶段，包括IF、ID、EX、MEM、WB五个阶段
- **Pipeline_Register**: 流水线寄存器，位于各阶段之间
- **Signal_Flow**: 信号流动动画，展示数据在流水线中的传递
- **Layout_Engine**: 布局引擎，负责计算器件位置避免重叠
- **Info_Panel**: 信息面板，显示选中器件的详细参数和信号

## Requirements

### Requirement 1: 正交直角布线系统

**User Story:** As a 用户, I want 所有连线采用正交直角布线, so that 数据通路图清晰专业、易于理解。

#### Acceptance Criteria

1. THE Orthogonal_Router SHALL render all connections using only horizontal and vertical line segments with 90-degree turns
2. WHEN a connection path is calculated, THE Orthogonal_Router SHALL ensure the path does not cross over any Component bounding box
3. WHEN multiple connections share the same routing channel, THE Orthogonal_Router SHALL maintain minimum spacing of 8 pixels between parallel lines
4. THE Orthogonal_Router SHALL support different line styles for data lines (solid), control lines (dashed), and forwarding lines (dotted)
5. WHEN a connection has multiple segments, THE Orthogonal_Router SHALL minimize the total number of turns while avoiding obstacles

### Requirement 2: 器件布局与防重叠

**User Story:** As a 用户, I want 所有CPU器件布局合理且不重叠, so that 数据通路图专业美观、信息清晰可读。

#### Acceptance Criteria

1. THE Layout_Engine SHALL position all Components within their designated Stage boundaries without overlap
2. WHEN calculating Component positions, THE Layout_Engine SHALL maintain minimum margin of 20 pixels between adjacent Components
3. THE Layout_Engine SHALL align Pipeline_Registers vertically between adjacent Stages
4. WHEN the viewport is resized, THE Layout_Engine SHALL recalculate positions to maintain proper spacing and alignment
5. THE Layout_Engine SHALL group related Components (e.g., MUX with its inputs) with consistent visual proximity

### Requirement 3: 鼠标交互与详细信息显示

**User Story:** As a 用户, I want 通过鼠标交互查看器件详细信息, so that 我能深入了解每个器件的功能和信号。

#### Acceptance Criteria

1. WHEN a user hovers over a Component, THE Visualizer SHALL display a Tooltip containing the component name, description, and signal list
2. WHEN a user clicks on a Component, THE Info_Panel SHALL display detailed information including input/output signals with bit widths
3. WHEN a user hovers over a Connection, THE Visualizer SHALL highlight the entire connection path and display signal name and bit width
4. THE Tooltip SHALL appear within 100ms of mouse hover and position itself to avoid viewport overflow
5. WHEN a user clicks outside any Component, THE Info_Panel SHALL clear the current selection

### Requirement 4: 流水线阶段可视化

**User Story:** As a 用户, I want 清晰区分五个流水线阶段, so that 我能理解指令在各阶段的执行过程。

#### Acceptance Criteria

1. THE Visualizer SHALL display five distinct Stage regions (IF, ID, EX, MEM, WB) with different background colors
2. WHEN a user clicks a Stage button, THE Visualizer SHALL highlight all Components belonging to that Stage
3. THE Visualizer SHALL display Stage labels with both English abbreviation and Chinese name
4. THE Visualizer SHALL render Pipeline_Registers as vertical bars spanning the full height between Stages
5. WHEN highlighting a Stage, THE Visualizer SHALL dim Components in other Stages to 40% opacity

### Requirement 5: 数据流动画效果

**User Story:** As a 用户, I want 看到数据在流水线中流动的动画, so that 我能直观理解数据传递过程。

#### Acceptance Criteria

1. WHEN the animation is enabled, THE Signal_Flow SHALL animate data movement along Connection paths using moving dots or dashes
2. THE Signal_Flow SHALL support animation speed control with at least 3 speed levels (slow, normal, fast)
3. WHEN a user pauses the animation, THE Signal_Flow SHALL freeze all animated elements in their current positions
4. THE Signal_Flow SHALL use different colors for data flow (blue), control flow (orange), and forwarding flow (pink)
5. WHEN animation is disabled, THE Visualizer SHALL display static connections without performance overhead

### Requirement 6: CPU架构参数展示

**User Story:** As a 用户, I want 查看完整的CPU架构参数, so that 我能了解CPU的技术规格。

#### Acceptance Criteria

1. THE Info_Panel SHALL display CPU architecture parameters including data width (32-bit), register count (32), instruction memory size (1024 words), and data memory size (1024 words)
2. THE Info_Panel SHALL display supported instruction count (37 instructions) with categorization (R-type, I-type, J-type)
3. WHEN a user selects an instruction category, THE Info_Panel SHALL list all instructions in that category with their encoding format
4. THE Visualizer SHALL display branch predictor parameters including BHT size (64 entries) and prediction algorithm (2-bit saturating counter)
5. THE Info_Panel SHALL display hazard handling capabilities including forwarding paths and stall conditions

### Requirement 7: 指令格式展示

**User Story:** As a 用户, I want 查看MIPS指令格式详情, so that 我能理解指令编码结构。

#### Acceptance Criteria

1. THE Info_Panel SHALL display R-type instruction format with fields: opcode[31:26], rs[25:21], rt[20:16], rd[15:11], shamt[10:6], funct[5:0]
2. THE Info_Panel SHALL display I-type instruction format with fields: opcode[31:26], rs[25:21], rt[20:16], immediate[15:0]
3. THE Info_Panel SHALL display J-type instruction format with fields: opcode[31:26], address[25:0]
4. WHEN a user selects an instruction, THE Info_Panel SHALL highlight the corresponding format fields with color coding
5. THE Info_Panel SHALL provide example instructions for each format type with binary encoding

### Requirement 8: 个人信息展示

**User Story:** As a 用户, I want 在界面上显示学号和姓名, so that 项目归属清晰明确。

#### Acceptance Criteria

1. THE Visualizer SHALL display student ID "2023212167" in the header area
2. THE Visualizer SHALL display student name "莫仁鹰" in the header area
3. THE Visualizer SHALL include student information in any exported images or documents
4. THE header SHALL maintain consistent styling with the overall dark theme design
5. THE student information SHALL be visible without scrolling on standard viewport sizes (1920x1080)

### Requirement 9: 响应式布局与缩放

**User Story:** As a 用户, I want 界面支持缩放和平移, so that 我能查看数据通路的任意细节。

#### Acceptance Criteria

1. WHEN a user scrolls the mouse wheel, THE Visualizer SHALL zoom in/out centered on the cursor position
2. WHEN a user drags with middle mouse button, THE Visualizer SHALL pan the viewport in the drag direction
3. THE Visualizer SHALL support zoom levels from 25% to 400% with smooth transitions
4. WHEN zoom level changes, THE Visualizer SHALL maintain text readability by adjusting font sizes appropriately
5. THE Visualizer SHALL provide zoom control buttons and a minimap for navigation

### Requirement 10: 现代前端技术栈

**User Story:** As a 开发者, I want 使用现代前端技术栈, so that 代码可维护、性能优良。

#### Acceptance Criteria

1. THE Visualizer SHALL be implemented using Vue 3 with Composition API for reactive state management
2. THE Visualizer SHALL use SVG for rendering Components and Connections with hardware acceleration
3. THE Visualizer SHALL use TypeScript for type-safe development
4. THE Visualizer SHALL achieve initial render time under 500ms on standard hardware
5. THE Visualizer SHALL maintain 60fps during animations and user interactions

### Requirement 11: 控制信号可视化

**User Story:** As a 用户, I want 查看控制信号的生成和传递, so that 我能理解控制单元的工作原理。

#### Acceptance Criteria

1. THE Visualizer SHALL display control signal paths from Control Unit to all controlled Components
2. WHEN a user hovers over a control signal line, THE Visualizer SHALL display the signal name and current value
3. THE Visualizer SHALL use distinct visual style (dashed orange lines) for control signals
4. THE Info_Panel SHALL display control signal truth table for different instruction types
5. WHEN a specific instruction is selected, THE Visualizer SHALL highlight active control signals for that instruction

### Requirement 12: 冒险处理可视化

**User Story:** As a 用户, I want 查看冒险检测和处理机制, so that 我能理解流水线冒险的解决方案。

#### Acceptance Criteria

1. THE Visualizer SHALL display Hazard Detection Unit with its input and output signals
2. THE Visualizer SHALL display Forwarding Unit with forward paths to EX stage MUXes
3. WHEN forwarding is active, THE Visualizer SHALL highlight the active forwarding path with distinct color (pink)
4. THE Info_Panel SHALL explain three types of hazards: data hazard, control hazard, and structural hazard
5. WHEN a stall condition is detected, THE Visualizer SHALL indicate the stalled stages with visual feedback

### Requirement 13: 分支预测器可视化

**User Story:** As a 用户, I want 查看分支预测器的工作原理, so that 我能理解分支预测机制。

#### Acceptance Criteria

1. THE Visualizer SHALL display Branch Predictor component with BHT (Branch History Table) visualization
2. THE Info_Panel SHALL display 2-bit saturating counter state machine diagram (SNT→WNT→WT→ST)
3. WHEN branch prediction is shown, THE Visualizer SHALL indicate prediction result (taken/not taken)
4. THE Info_Panel SHALL explain prediction accuracy impact on CPI performance
5. THE Visualizer SHALL show branch target calculation path from ID stage

### Requirement 14: 导出与分享功能

**User Story:** As a 用户, I want 导出数据通路图, so that 我能在报告或演示中使用。

#### Acceptance Criteria

1. WHEN a user clicks export button, THE Visualizer SHALL generate PNG image of current viewport
2. THE Visualizer SHALL support SVG export for vector graphics quality
3. THE exported image SHALL include student information watermark
4. THE Visualizer SHALL support full datapath export at high resolution (4K)
5. IF export fails, THEN THE Visualizer SHALL display error message with retry option

### Requirement 15: 绿蓝极光星空银河风格视觉设计

**User Story:** As a 用户, I want 界面采用绿蓝极光星空银河风格, so that 视觉效果震撼专业、科技感十足。

#### Acceptance Criteria

1. THE Visualizer SHALL use deep space dark blue background (#0a0e1a to #0d1a2d) with aurora-colored text (#e0f7fa, #00e5ff, #00ffc8)
2. THE Visualizer SHALL display animated starfield background with twinkling star particles
3. THE Visualizer SHALL use aurora-style gradient fills for Components (cyan-blue #00b4d8 to teal-green #00c896)
4. THE Visualizer SHALL apply glow effects (box-shadow with aurora colors) on component hover
5. THE Visualizer SHALL animate data flow lines with aurora shimmer effect (cyan to green gradient animation)
6. THE Visualizer SHALL display subtle aurora wave animation in the background
7. THE Visualizer SHALL use consistent aurora color coding: cyan-blue for memory, teal-green for registers, bright cyan for ALU, aurora-green for control, purple-pink for hazard units
