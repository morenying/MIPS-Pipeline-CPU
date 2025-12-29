// 导出管理器 - PNG/SVG导出功能
// 学号: 2023212167 | 姓名: 莫仁鹰

export interface ExportOptions {
  format: 'png' | 'svg';
  scale: number;
  includeWatermark: boolean;
  filename?: string;
}

export class ExportManager {
  private studentId = '2023212167';
  private studentName = '莫仁鹰';

  async exportSVG(svgElement: SVGSVGElement, options: Partial<ExportOptions> = {}): Promise<void> {
    const { includeWatermark = true, filename = 'cpu-datapath' } = options;

    try {
      // 克隆SVG元素
      const clonedSvg = svgElement.cloneNode(true) as SVGSVGElement;
      
      // 添加水印
      if (includeWatermark) {
        this.addWatermark(clonedSvg);
      }

      // 获取SVG字符串
      const serializer = new XMLSerializer();
      let svgString = serializer.serializeToString(clonedSvg);
      
      // 添加XML声明和样式
      svgString = '<?xml version="1.0" encoding="UTF-8"?>\n' + svgString;

      // 创建Blob并下载
      const blob = new Blob([svgString], { type: 'image/svg+xml;charset=utf-8' });
      this.downloadBlob(blob, `${filename}.svg`);
    } catch (error) {
      console.error('SVG导出失败:', error);
      throw new Error('SVG导出失败，请重试');
    }
  }

  async exportPNG(svgElement: SVGSVGElement, options: Partial<ExportOptions> = {}): Promise<void> {
    const { scale = 2, includeWatermark = true, filename = 'cpu-datapath' } = options;

    try {
      // 克隆SVG元素
      const clonedSvg = svgElement.cloneNode(true) as SVGSVGElement;
      
      // 添加水印
      if (includeWatermark) {
        this.addWatermark(clonedSvg);
      }

      // 获取SVG尺寸
      const viewBox = clonedSvg.getAttribute('viewBox')?.split(' ').map(Number) || [0, 0, 1800, 900];
      const width = viewBox[2] * scale;
      const height = viewBox[3] * scale;

      // 创建Canvas
      const canvas = document.createElement('canvas');
      canvas.width = width;
      canvas.height = height;
      const ctx = canvas.getContext('2d');

      if (!ctx) {
        throw new Error('无法创建Canvas上下文');
      }

      // 绘制背景
      ctx.fillStyle = '#0a0e1a';
      ctx.fillRect(0, 0, width, height);

      // 将SVG转换为图像
      const serializer = new XMLSerializer();
      const svgString = serializer.serializeToString(clonedSvg);
      const svgBlob = new Blob([svgString], { type: 'image/svg+xml;charset=utf-8' });
      const url = URL.createObjectURL(svgBlob);

      const img = new Image();
      img.onload = () => {
        ctx.drawImage(img, 0, 0, width, height);
        URL.revokeObjectURL(url);

        // 转换为PNG并下载
        canvas.toBlob((blob) => {
          if (blob) {
            this.downloadBlob(blob, `${filename}.png`);
          }
        }, 'image/png');
      };

      img.onerror = () => {
        URL.revokeObjectURL(url);
        throw new Error('图像加载失败');
      };

      img.src = url;
    } catch (error) {
      console.error('PNG导出失败:', error);
      throw new Error('PNG导出失败，请重试');
    }
  }

  async exportHighRes(svgElement: SVGSVGElement, options: Partial<ExportOptions> = {}): Promise<void> {
    // 4K导出 (3840x2160)
    return this.exportPNG(svgElement, { ...options, scale: 4 });
  }

  private addWatermark(svg: SVGSVGElement): void {
    const viewBox = svg.getAttribute('viewBox')?.split(' ').map(Number) || [0, 0, 1800, 900];
    const width = viewBox[2];
    const height = viewBox[3];

    // 创建水印组
    const watermarkGroup = document.createElementNS('http://www.w3.org/2000/svg', 'g');
    watermarkGroup.setAttribute('class', 'watermark');

    // 背景矩形
    const bgRect = document.createElementNS('http://www.w3.org/2000/svg', 'rect');
    bgRect.setAttribute('x', String(width - 200));
    bgRect.setAttribute('y', String(height - 50));
    bgRect.setAttribute('width', '190');
    bgRect.setAttribute('height', '40');
    bgRect.setAttribute('rx', '6');
    bgRect.setAttribute('fill', 'rgba(13, 26, 45, 0.9)');
    bgRect.setAttribute('stroke', 'rgba(0, 229, 255, 0.3)');
    bgRect.setAttribute('stroke-width', '1');
    watermarkGroup.appendChild(bgRect);

    // 学号文本
    const idText = document.createElementNS('http://www.w3.org/2000/svg', 'text');
    idText.setAttribute('x', String(width - 105));
    idText.setAttribute('y', String(height - 32));
    idText.setAttribute('text-anchor', 'middle');
    idText.setAttribute('fill', '#00e5ff');
    idText.setAttribute('font-size', '11');
    idText.setAttribute('font-family', 'Consolas, monospace');
    idText.textContent = this.studentId;
    watermarkGroup.appendChild(idText);

    // 姓名文本
    const nameText = document.createElementNS('http://www.w3.org/2000/svg', 'text');
    nameText.setAttribute('x', String(width - 105));
    nameText.setAttribute('y', String(height - 18));
    nameText.setAttribute('text-anchor', 'middle');
    nameText.setAttribute('fill', '#00ffc8');
    nameText.setAttribute('font-size', '12');
    nameText.setAttribute('font-weight', '600');
    nameText.textContent = this.studentName;
    watermarkGroup.appendChild(nameText);

    svg.appendChild(watermarkGroup);
  }

  private downloadBlob(blob: Blob, filename: string): void {
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.download = filename;
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    URL.revokeObjectURL(url);
  }
}

export const exportManager = new ExportManager();
