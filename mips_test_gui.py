#!/usr/bin/env python3
"""
MIPS CPU Test GUI - 图形化测试界面
学号: 2023212167
功能: 一键编译、运行、查看波形

使用方法:
    python mips_test_gui.py
"""

import tkinter as tk
from tkinter import ttk, scrolledtext
import subprocess
import threading
import os
import sys

# 项目根目录
PROJECT_ROOT = os.path.dirname(os.path.abspath(__file__))

# 测试配置
TESTS = {
    'student_id': {
        'name': 'Student ID Test',
        'name_cn': '学号验证测试',
        'desc': '10 ADDI instructions, ~20 cycles',
        'compile': 'iverilog -o test_student_id.vvp -I rtl/include -g2012 rtl/*.v tb/test_student_id_simple.v',
        'run': 'vvp test_student_id.vvp',
        'vcd': 'student_id.vcd',
        'color': '#00ff88'
    },
    'forwarding': {
        'name': 'Forwarding Test',
        'name_cn': '数据前推测试',
        'desc': '3 instructions, ~10 cycles',
        'compile': 'iverilog -o test_fwd.vvp -I rtl/include -g2012 rtl/*.v tb/test_forwarding_simple.v',
        'run': 'vvp test_fwd.vvp',
        'vcd': 'forwarding.vcd',
        'color': '#ff66aa'
    },
    'loaduse': {
        'name': 'Load-Use Hazard Test',
        'name_cn': 'Load-Use冒险测试',
        'desc': '2 instructions, ~10 cycles',
        'compile': 'iverilog -o test_lu.vvp -I rtl/include -g2012 rtl/*.v tb/test_loaduse_simple.v',
        'run': 'vvp test_lu.vvp',
        'vcd': 'loaduse.vcd',
        'color': '#ffaa44'
    },
    'branch': {
        'name': 'Branch Prediction Test',
        'name_cn': '分支预测测试',
        'desc': '4 instructions, ~12 cycles',
        'compile': 'iverilog -o test_br.vvp -I rtl/include -g2012 rtl/*.v tb/test_branch_simple.v',
        'run': 'vvp test_br.vvp',
        'vcd': 'branch.vcd',
        'color': '#aa66ff'
    }
}

class MIPSTestGUI:
    def __init__(self, root):
        self.root = root
        self.root.title("MIPS CPU Test Suite - 2023212167")
        self.root.geometry("900x700")
        self.root.configure(bg='#0a1628')
        
        # 设置样式
        self.setup_styles()
        
        # 创建主框架
        self.create_widgets()
        
        # 初始化输出
        self.log("=" * 60)
        self.log("  MIPS CPU Test Suite")
        self.log("  Student ID: 2023212167")
        self.log("=" * 60)
        self.log(f"  Project: {PROJECT_ROOT}")
        self.log("")
        self.log("  Click buttons to compile, run, or view waveforms.")
        self.log("")
    
    def setup_styles(self):
        style = ttk.Style()
        style.theme_use('clam')
        
        # 配置按钮样式
        style.configure('Compile.TButton', font=('Segoe UI', 9, 'bold'))
        style.configure('Run.TButton', font=('Segoe UI', 9, 'bold'))
        style.configure('Wave.TButton', font=('Segoe UI', 9, 'bold'))
    
    def create_widgets(self):
        # 标题
        title_frame = tk.Frame(self.root, bg='#0a1628')
        title_frame.pack(fill='x', pady=15)
        
        title = tk.Label(title_frame, 
                        text="MIPS CPU Test Suite",
                        font=('Segoe UI', 24, 'bold'),
                        fg='#00ffaa',
                        bg='#0a1628')
        title.pack()
        
        subtitle = tk.Label(title_frame,
                           text="Five-Stage Pipeline Processor | Student ID: 2023212167",
                           font=('Segoe UI', 11),
                           fg='#88ccff',
                           bg='#0a1628')
        subtitle.pack()
        
        # 测试卡片区域
        cards_frame = tk.Frame(self.root, bg='#0a1628')
        cards_frame.pack(fill='x', padx=20, pady=10)
        
        # 创建2x2网格
        for i, (test_id, test) in enumerate(TESTS.items()):
            row = i // 2
            col = i % 2
            self.create_test_card(cards_frame, test_id, test, row, col)
        
        # 终端输出区域
        terminal_frame = tk.Frame(self.root, bg='#0a1628')
        terminal_frame.pack(fill='both', expand=True, padx=20, pady=10)
        
        # 终端标题栏
        terminal_header = tk.Frame(terminal_frame, bg='#1a2a3a')
        terminal_header.pack(fill='x')
        
        # 终端圆点
        dots_frame = tk.Frame(terminal_header, bg='#1a2a3a')
        dots_frame.pack(side='left', padx=10, pady=8)
        
        for color in ['#ff5f56', '#ffbd2e', '#27ca40']:
            dot = tk.Canvas(dots_frame, width=12, height=12, bg='#1a2a3a', highlightthickness=0)
            dot.create_oval(2, 2, 10, 10, fill=color, outline='')
            dot.pack(side='left', padx=2)
        
        tk.Label(terminal_header, text="Terminal Output", 
                font=('Segoe UI', 10), fg='#888', bg='#1a2a3a').pack(side='left', padx=10)
        
        # 清除按钮
        clear_btn = tk.Button(terminal_header, text="Clear", 
                             command=self.clear_output,
                             font=('Segoe UI', 9),
                             fg='#888', bg='#2a3a4a',
                             relief='flat', padx=10)
        clear_btn.pack(side='right', padx=10, pady=5)
        
        # 终端输出
        self.output = scrolledtext.ScrolledText(terminal_frame,
                                                font=('Consolas', 10),
                                                bg='#0a1020',
                                                fg='#00ff88',
                                                insertbackground='#00ff88',
                                                relief='flat',
                                                wrap='word')
        self.output.pack(fill='both', expand=True)
        
        # 配置标签颜色
        self.output.tag_configure('success', foreground='#00ff88')
        self.output.tag_configure('error', foreground='#ff6666')
        self.output.tag_configure('info', foreground='#66aaff')
        self.output.tag_configure('warning', foreground='#ffaa44')
        self.output.tag_configure('cmd', foreground='#ffcc00')
    
    def create_test_card(self, parent, test_id, test, row, col):
        # 卡片框架
        card = tk.Frame(parent, bg='#1a2a3a', relief='flat', bd=0)
        card.grid(row=row, column=col, padx=8, pady=8, sticky='nsew')
        
        parent.grid_columnconfigure(col, weight=1)
        parent.grid_rowconfigure(row, weight=1)
        
        # 内边距框架
        inner = tk.Frame(card, bg='#1a2a3a')
        inner.pack(fill='both', expand=True, padx=15, pady=12)
        
        # 标题
        title = tk.Label(inner, text=test['name'],
                        font=('Segoe UI', 12, 'bold'),
                        fg=test['color'],
                        bg='#1a2a3a')
        title.pack(anchor='w')
        
        # 描述
        desc = tk.Label(inner, text=test['desc'],
                       font=('Segoe UI', 9),
                       fg='#aaccee',
                       bg='#1a2a3a')
        desc.pack(anchor='w', pady=(2, 10))
        
        # 按钮框架
        btn_frame = tk.Frame(inner, bg='#1a2a3a')
        btn_frame.pack(fill='x')
        
        # 编译按钮
        compile_btn = tk.Button(btn_frame, text="Compile",
                               command=lambda t=test_id: self.compile(t),
                               font=('Segoe UI', 9, 'bold'),
                               fg='white', bg='#00aa66',
                               activebackground='#00cc77',
                               relief='flat', padx=12, pady=5)
        compile_btn.pack(side='left', padx=(0, 5))
        
        # 运行按钮
        run_btn = tk.Button(btn_frame, text="Run",
                           command=lambda t=test_id: self.run(t),
                           font=('Segoe UI', 9, 'bold'),
                           fg='white', bg='#0088cc',
                           activebackground='#00aaee',
                           relief='flat', padx=12, pady=5)
        run_btn.pack(side='left', padx=(0, 5))
        
        # 波形按钮
        wave_btn = tk.Button(btn_frame, text="Wave",
                            command=lambda t=test_id: self.wave(t),
                            font=('Segoe UI', 9, 'bold'),
                            fg='white', bg='#aa44cc',
                            activebackground='#cc66ee',
                            relief='flat', padx=12, pady=5)
        wave_btn.pack(side='left', padx=(0, 5))
        
        # 全部按钮
        all_btn = tk.Button(btn_frame, text="All",
                           command=lambda t=test_id: self.compile_and_run(t),
                           font=('Segoe UI', 9, 'bold'),
                           fg='white', bg='#ff8844',
                           activebackground='#ffaa66',
                           relief='flat', padx=12, pady=5)
        all_btn.pack(side='left')
    
    def log(self, msg, tag=''):
        self.output.insert('end', msg + '\n', tag)
        self.output.see('end')
    
    def clear_output(self):
        self.output.delete('1.0', 'end')
        self.log("Terminal cleared.", 'info')
    
    def run_command(self, cmd, callback=None):
        """在后台线程运行命令"""
        def worker():
            try:
                result = subprocess.run(
                    cmd,
                    shell=True,
                    cwd=PROJECT_ROOT,
                    capture_output=True,
                    text=True,
                    timeout=60
                )
                self.root.after(0, lambda: self.handle_result(result, callback))
            except subprocess.TimeoutExpired:
                self.root.after(0, lambda: self.log("Command timed out!", 'error'))
            except Exception as e:
                self.root.after(0, lambda: self.log(f"Error: {e}", 'error'))
        
        thread = threading.Thread(target=worker)
        thread.daemon = True
        thread.start()
    
    def handle_result(self, result, callback=None):
        if result.stdout:
            self.log(result.stdout.strip(), 'success')
        if result.stderr:
            tag = 'warning' if result.returncode == 0 else 'error'
            self.log(result.stderr.strip(), tag)
        
        if result.returncode == 0:
            self.log("[SUCCESS]", 'success')
        else:
            self.log("[FAILED]", 'error')
        
        self.log("")
        
        if callback:
            callback(result.returncode == 0)
    
    def compile(self, test_id):
        test = TESTS[test_id]
        self.log("=" * 50, 'info')
        self.log(f"Compiling: {test['name']}", 'info')
        self.log("=" * 50, 'info')
        self.log(f"> {test['compile']}", 'cmd')
        self.log("")
        
        self.run_command(test['compile'])
    
    def run(self, test_id):
        test = TESTS[test_id]
        self.log("=" * 50, 'info')
        self.log(f"Running: {test['name']}", 'info')
        self.log("=" * 50, 'info')
        self.log(f"> {test['run']}", 'cmd')
        self.log("")
        
        self.run_command(test['run'])
    
    def wave(self, test_id):
        test = TESTS[test_id]
        vcd_path = os.path.join(PROJECT_ROOT, test['vcd'])
        
        self.log("=" * 50, 'info')
        self.log(f"Opening GTKWave: {test['name']}", 'info')
        self.log("=" * 50, 'info')
        
        if not os.path.exists(vcd_path):
            self.log(f"Error: VCD file not found: {test['vcd']}", 'error')
            self.log("Please compile and run first!", 'warning')
            self.log("")
            return
        
        self.log(f"> gtkwave {test['vcd']}", 'cmd')
        
        try:
            if sys.platform == 'win32':
                subprocess.Popen(f'start gtkwave {test["vcd"]}', shell=True, cwd=PROJECT_ROOT)
            else:
                subprocess.Popen(['gtkwave', test['vcd']], cwd=PROJECT_ROOT)
            self.log("GTKWave opened!", 'success')
        except Exception as e:
            self.log(f"Error opening GTKWave: {e}", 'error')
        
        self.log("")
    
    def compile_and_run(self, test_id):
        test = TESTS[test_id]
        self.log("=" * 50, 'info')
        self.log(f"Compile & Run: {test['name']}", 'info')
        self.log("=" * 50, 'info')
        self.log(f"> {test['compile']}", 'cmd')
        self.log("")
        
        def on_compile_done(success):
            if success:
                self.log(f"> {test['run']}", 'cmd')
                self.log("")
                self.run_command(test['run'])
            else:
                self.log("Compilation failed, skipping run.", 'error')
                self.log("")
        
        self.run_command(test['compile'], on_compile_done)

def main():
    root = tk.Tk()
    app = MIPSTestGUI(root)
    root.mainloop()

if __name__ == '__main__':
    main()
