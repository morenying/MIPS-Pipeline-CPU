#!/usr/bin/env python3
"""
MIPS CPU Test Server - 后端服务
学号: 2023212167
功能: 执行编译、运行、打开波形的终端命令
"""

from flask import Flask, jsonify, request, send_from_directory
from flask_cors import CORS
import subprocess
import os
import sys

app = Flask(__name__, static_folder='../docs')
CORS(app)

# 项目根目录
PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# 测试配置
TESTS = {
    'student_id': {
        'name': '学号验证测试',
        'compile': 'iverilog -o test_student_id.vvp -I rtl/include -g2012 rtl/*.v tb/test_student_id_simple.v',
        'run': 'vvp test_student_id.vvp',
        'wave': 'gtkwave student_id.vcd',
        'vcd': 'student_id.vcd'
    },
    'forwarding': {
        'name': '数据前推测试',
        'compile': 'iverilog -o test_fwd.vvp -I rtl/include -g2012 rtl/*.v tb/test_forwarding_simple.v',
        'run': 'vvp test_fwd.vvp',
        'wave': 'gtkwave forwarding.vcd',
        'vcd': 'forwarding.vcd'
    },
    'loaduse': {
        'name': 'Load-Use冒险测试',
        'compile': 'iverilog -o test_lu.vvp -I rtl/include -g2012 rtl/*.v tb/test_loaduse_simple.v',
        'run': 'vvp test_lu.vvp',
        'wave': 'gtkwave loaduse.vcd',
        'vcd': 'loaduse.vcd'
    },
    'branch': {
        'name': '分支预测测试',
        'compile': 'iverilog -o test_br.vvp -I rtl/include -g2012 rtl/*.v tb/test_branch_simple.v',
        'run': 'vvp test_br.vvp',
        'wave': 'gtkwave branch.vcd',
        'vcd': 'branch.vcd'
    },
    'cpi_compare': {
        'name': 'CPI对比测试',
        'compile': 'iverilog -o test_cpi_compare.vvp -D SIMULATION tb/test_cpi_compare.v rtl/mips_cpu_configurable.v',
        'run': 'vvp test_cpi_compare.vvp',
        'wave': 'gtkwave cpi_compare.vcd',
        'vcd': 'cpi_compare.vcd'
    }
}

def run_command(cmd, cwd=None):
    """执行命令并返回输出"""
    try:
        # Windows下使用shell=True
        result = subprocess.run(
            cmd,
            shell=True,
            cwd=cwd or PROJECT_ROOT,
            capture_output=True,
            text=True,
            timeout=60
        )
        return {
            'success': result.returncode == 0,
            'stdout': result.stdout,
            'stderr': result.stderr,
            'returncode': result.returncode
        }
    except subprocess.TimeoutExpired:
        return {
            'success': False,
            'stdout': '',
            'stderr': 'Command timed out (60s)',
            'returncode': -1
        }
    except Exception as e:
        return {
            'success': False,
            'stdout': '',
            'stderr': str(e),
            'returncode': -1
        }

@app.route('/')
def index():
    """返回主页"""
    return send_from_directory(app.static_folder, 'test_gui_real.html')

@app.route('/api/tests')
def get_tests():
    """获取所有测试列表"""
    return jsonify(TESTS)

@app.route('/api/compile/<test_id>')
def compile_test(test_id):
    """编译测试"""
    if test_id not in TESTS:
        return jsonify({'success': False, 'error': 'Unknown test'}), 404
    
    test = TESTS[test_id]
    result = run_command(test['compile'])
    
    return jsonify({
        'test': test_id,
        'name': test['name'],
        'action': 'compile',
        'command': test['compile'],
        **result
    })

@app.route('/api/run/<test_id>')
def run_test(test_id):
    """运行测试"""
    if test_id not in TESTS:
        return jsonify({'success': False, 'error': 'Unknown test'}), 404
    
    test = TESTS[test_id]
    result = run_command(test['run'])
    
    return jsonify({
        'test': test_id,
        'name': test['name'],
        'action': 'run',
        'command': test['run'],
        **result
    })

@app.route('/api/wave/<test_id>')
def open_wave(test_id):
    """打开波形查看器"""
    if test_id not in TESTS:
        return jsonify({'success': False, 'error': 'Unknown test'}), 404
    
    test = TESTS[test_id]
    vcd_path = os.path.join(PROJECT_ROOT, test['vcd'])
    
    # 检查VCD文件是否存在
    if not os.path.exists(vcd_path):
        return jsonify({
            'success': False,
            'error': f"VCD file not found: {test['vcd']}. Please compile and run first."
        })
    
    # 异步打开GTKWave (不等待)
    try:
        if sys.platform == 'win32':
            subprocess.Popen(f'start gtkwave {test["vcd"]}', shell=True, cwd=PROJECT_ROOT)
        else:
            subprocess.Popen(['gtkwave', test['vcd']], cwd=PROJECT_ROOT)
        
        return jsonify({
            'success': True,
            'test': test_id,
            'name': test['name'],
            'action': 'wave',
            'command': test['wave'],
            'message': f'GTKWave opened with {test["vcd"]}'
        })
    except Exception as e:
        return jsonify({
            'success': False,
            'error': str(e)
        })

@app.route('/api/compile_and_run/<test_id>')
def compile_and_run(test_id):
    """编译并运行测试"""
    if test_id not in TESTS:
        return jsonify({'success': False, 'error': 'Unknown test'}), 404
    
    test = TESTS[test_id]
    
    # 先编译
    compile_result = run_command(test['compile'])
    if not compile_result['success']:
        return jsonify({
            'test': test_id,
            'name': test['name'],
            'action': 'compile_and_run',
            'phase': 'compile',
            **compile_result
        })
    
    # 再运行
    run_result = run_command(test['run'])
    
    return jsonify({
        'test': test_id,
        'name': test['name'],
        'action': 'compile_and_run',
        'compile_output': compile_result['stdout'] + compile_result['stderr'],
        'run_output': run_result['stdout'] + run_result['stderr'],
        'success': run_result['success']
    })

@app.route('/api/status')
def status():
    """服务器状态"""
    return jsonify({
        'status': 'running',
        'project_root': PROJECT_ROOT,
        'student_id': '2023212167'
    })

if __name__ == '__main__':
    print("=" * 60)
    print("  MIPS CPU Test Server")
    print("  学号: 2023212167")
    print("=" * 60)
    print(f"  项目目录: {PROJECT_ROOT}")
    print(f"  访问地址: http://localhost:5000")
    print("=" * 60)
    
    app.run(host='0.0.0.0', port=5000, debug=True)
