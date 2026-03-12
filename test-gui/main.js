const { app, BrowserWindow, ipcMain } = require('electron');
const path = require('path');
const { spawn, exec } = require('child_process');

// 项目根目录 (上一级)
const PROJECT_ROOT = path.dirname(__dirname);

let mainWindow;

function createWindow() {
    mainWindow = new BrowserWindow({
        width: 1100,
        height: 800,
        minWidth: 900,
        minHeight: 600,
        webPreferences: {
            nodeIntegration: true,
            contextIsolation: false
        },
        backgroundColor: '#000011',
        titleBarStyle: 'hidden',
        titleBarOverlay: {
            color: '#0a1628',
            symbolColor: '#00ffaa'
        },
        icon: path.join(__dirname, 'icon.png')
    });

    mainWindow.loadFile('index.html');
    
    // 开发时打开DevTools
    // mainWindow.webContents.openDevTools();
}

app.whenReady().then(createWindow);

app.on('window-all-closed', () => {
    if (process.platform !== 'darwin') {
        app.quit();
    }
});

app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) {
        createWindow();
    }
});

// 测试配置
const TESTS = {
    student_id: {
        name: 'Student ID Test',
        compile: 'iverilog -o test_student_id.vvp -I rtl/include -g2012 rtl/*.v tb/test_student_id_simple.v',
        run: 'vvp test_student_id.vvp',
        vcd: 'student_id.vcd',
        gtkw: 'test-gui/waves/student_id.gtkw'
    },
    forwarding: {
        name: 'Forwarding Test',
        compile: 'iverilog -o test_fwd.vvp -I rtl/include -g2012 rtl/*.v tb/test_forwarding_simple.v',
        run: 'vvp test_fwd.vvp',
        vcd: 'forwarding.vcd',
        gtkw: 'test-gui/waves/forwarding.gtkw'
    },
    loaduse: {
        name: 'Load-Use Hazard Test',
        compile: 'iverilog -o test_lu.vvp -I rtl/include -g2012 rtl/*.v tb/test_loaduse_simple.v',
        run: 'vvp test_lu.vvp',
        vcd: 'loaduse.vcd',
        gtkw: 'test-gui/waves/loaduse.gtkw'
    },
    branch: {
        name: 'Branch Prediction Test',
        compile: 'iverilog -o test_br.vvp -I rtl/include -g2012 rtl/*.v tb/test_branch_simple.v',
        run: 'vvp test_br.vvp',
        vcd: 'branch.vcd',
        gtkw: 'test-gui/waves/branch.gtkw'
    },
    cpi_compare: {
        name: 'CPI Compare Test (Forwarding vs No-Forwarding)',
        compile: 'iverilog -o test_cpi_compare.vvp -D SIMULATION tb/test_cpi_compare.v rtl/mips_cpu_configurable.v',
        run: 'vvp test_cpi_compare.vvp',
        vcd: 'cpi_compare.vcd',
        gtkw: 'test-gui/waves/cpi_compare.gtkw'
    }
};

// IPC: 执行命令
ipcMain.handle('run-command', async (event, { command, testId }) => {
    return new Promise((resolve) => {
        exec(command, { cwd: PROJECT_ROOT, timeout: 60000 }, (error, stdout, stderr) => {
            resolve({
                success: !error,
                stdout: stdout,
                stderr: stderr,
                code: error ? error.code : 0
            });
        });
    });
});

// IPC: 编译测试
ipcMain.handle('compile', async (event, testId) => {
    const test = TESTS[testId];
    if (!test) return { success: false, error: 'Unknown test' };
    
    return new Promise((resolve) => {
        exec(test.compile, { cwd: PROJECT_ROOT, timeout: 60000 }, (error, stdout, stderr) => {
            resolve({
                success: !error,
                command: test.compile,
                stdout: stdout,
                stderr: stderr
            });
        });
    });
});

// IPC: 运行测试
ipcMain.handle('run-test', async (event, testId) => {
    const test = TESTS[testId];
    if (!test) return { success: false, error: 'Unknown test' };
    
    return new Promise((resolve) => {
        exec(test.run, { cwd: PROJECT_ROOT, timeout: 60000 }, (error, stdout, stderr) => {
            resolve({
                success: !error,
                command: test.run,
                stdout: stdout,
                stderr: stderr
            });
        });
    });
});

// IPC: 打开波形
ipcMain.handle('open-wave', async (event, testId) => {
    const test = TESTS[testId];
    if (!test) return { success: false, error: 'Unknown test' };
    
    const fs = require('fs');
    const vcdPath = path.join(PROJECT_ROOT, test.vcd);
    const gtkwPath = path.join(PROJECT_ROOT, test.gtkw);
    
    if (!fs.existsSync(vcdPath)) {
        return { success: false, error: `VCD file not found: ${test.vcd}` };
    }
    
    // 检查是否有预设的信号配置文件
    let cmd;
    if (fs.existsSync(gtkwPath)) {
        // 使用预设信号配置打开
        cmd = process.platform === 'win32' 
            ? `start gtkwave "${test.gtkw}"`
            : `gtkwave "${test.gtkw}"`;
    } else {
        // 直接打开VCD文件
        cmd = process.platform === 'win32' 
            ? `start gtkwave ${test.vcd}`
            : `gtkwave ${test.vcd}`;
    }
    
    exec(cmd, { cwd: PROJECT_ROOT });
    
    const hasPreset = fs.existsSync(gtkwPath);
    return { 
        success: true, 
        message: hasPreset 
            ? `GTKWave已打开，已加载预设信号: ${test.vcd}` 
            : `GTKWave已打开: ${test.vcd}`,
        hasPreset: hasPreset
    };
});

// IPC: 获取项目路径
ipcMain.handle('get-project-root', () => PROJECT_ROOT);

// IPC: 获取测试列表
ipcMain.handle('get-tests', () => TESTS);
