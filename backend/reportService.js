
const PDFDocument = require('pdfkit');
const { ChartJSNodeCanvas } = require('chartjs-node-canvas');
const fs = require('fs');

// Define as dimensões do gráfico
const width = 400;
const height = 250;

// Configuração do gráfico (usando o formato do Chart.js)
const configuration = {
    type: 'bar',
    data: {
        labels: ['Ano 1', 'Ano 2', 'Ano 3', 'Ano 4', 'Ano 5'],
        datasets: [{
            label: 'Fluxo de Caixa Anual (R$)',
            data: [5000, 7500, 6000, 8000, 9500],
            backgroundColor: 'rgba(54, 162, 235, 0.6)',
            borderColor: 'rgba(54, 162, 235, 1)',
            borderWidth: 1
        }]
    },
    options: {
        scales: {
            y: {
                beginAtZero: true
            }
        }
    }
};

// Função assíncrona para gerar o relatório
async function generateReport(simulationData) {
    // 1. Gerar o gráfico como uma imagem em buffer
    const chartJSNodeCanvas = new ChartJSNodeCanvas({ width, height });
    const imageBuffer = await chartJSNodeCanvas.renderToBuffer(configuration);

    // 2. Criar o documento PDF
    return new Promise((resolve, reject) => {
        const doc = new PDFDocument({ margin: 50 });
        const buffers = [];

        doc.on('data', buffers.push.bind(buffers));
        doc.on('end', () => {
            const pdfData = Buffer.concat(buffers);
            resolve(pdfData);
        });
        doc.on('error', reject);

        // Adiciona o logo (opcional, se o arquivo existir)
        const logoPath = 'C:\\Users\\igord\\Documents\\esl-novelo\\logonovelo.png';
        if (fs.existsSync(logoPath)) {
            doc.image(logoPath, {
                fit: [100, 100],
                align: 'center',
                valign: 'top'
            }).moveDown(2);
        }

        // Adiciona o conteúdo do texto ao PDF
        doc.fontSize(18).text('Relatório de Simulação de Investimento', { align: 'center' });
        doc.moveDown(2);

        doc.fontSize(14).text('Dados Financeiros Estimados:', { underline: true });
        doc.moveDown();
        doc.fontSize(12).text(`CAPEX (Investimento Inicial): R$ ${simulationData.capex || 'N/A'}`);
        doc.fontSize(12).text(`OPEX (Custo Operacional Anual): R$ ${simulationData.opex || 'N/A'}`);
        doc.fontSize(12).text(`LCOE (Custo Nivelado da Energia): R$ ${simulationData.lcoe || 'N/A'} / kWh`);
        doc.moveDown(2);

        // Adiciona o gráfico gerado ao PDF
        doc.fontSize(14).text('Projeção de Fluxo de Caixa:', { underline: true });
        doc.moveDown();
        doc.image(imageBuffer, {
            fit: [450, 450],
            align: 'center'
        });

        // Finaliza o PDF
        doc.end();
    });
}

module.exports = { generateReport };
