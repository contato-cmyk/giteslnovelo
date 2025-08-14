
import 'package:flutter/material.dart';

class GuiaAquisicaoScreen extends StatelessWidget {
  const GuiaAquisicaoScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guia para Aquisição'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: const [
          ExpansionTile(
            title: Text('1. Dimensionamento do Sistema'),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'O primeiro passo é calcular o tamanho ideal do seu sistema de energia solar. Isso depende do seu consumo médio de energia, da área disponível para instalação dos painéis e da irradiação solar na sua região.\n'
                  '- **Consumo de Energia:** Verifique suas contas de luz dos últimos 12 meses para saber seu consumo médio mensal em kWh.\n'
                  '- **Área Disponível:** Meça a área do seu telhado ou do local onde os painéis serão instalados.\n'
                  '- **Irradiação Solar:** Consulte o Atlas Solarimétrico do Brasil para saber a irradiação solar na sua cidade.'
                ),
              ),
            ],
          ),
          ExpansionTile(
            title: Text('2. Escolha dos Equipamentos'),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'A qualidade dos equipamentos é fundamental para a eficiência e a durabilidade do seu sistema.\n\n'
                  '- **Painéis Solares:** Pesquise por marcas com boa reputação e verifique a eficiência, a garantia e a certificação do INMETRO.\n'
                  '- **Inversores:** O inversor é o coração do sistema. Escolha um modelo adequado à potência do seu sistema e com boa garantia.\n'
                  '- **Estruturas de Fixação:** As estruturas devem ser de material resistente e adequadas ao seu tipo de telhado.'
                ),
              ),
            ],
          ),
          ExpansionTile(
            title: Text('3. Análise do Local de Instalação'),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'O local de instalação dos painéis deve ser bem avaliado para garantir a máxima geração de energia.\n\n'
                  '- **Orientação e Inclinação:** A melhor orientação é para o norte geográfico, com a inclinação igual à latitude do local.\n'
                  '- **Sombreamento:** Verifique se não há sombras de árvores, prédios ou outros obstáculos no local de instalação.\n'
                  '- **Condições do Telhado:** O telhado deve estar em boas condições para suportar o peso dos painéis.'
                ),
              ),
            ],
          ),
          ExpansionTile(
            title: Text('4. Seleção da Empresa Instaladora'),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'A escolha da empresa instaladora é tão importante quanto a escolha dos equipamentos.\n\n'
                  '- **Experiência e Qualificações:** Verifique a experiência da empresa, as qualificações dos profissionais e se ela possui registro no CREA.\n'
                  '- **Orçamentos:** Solicite orçamentos de pelo menos três empresas diferentes e compare os preços, os equipamentos e os serviços inclusos.\n'
                  '- **Visita Técnica:** A empresa deve fazer uma visita técnica ao local de instalação antes de apresentar o orçamento final.'
                ),
              ),
            ],
          ),
          ExpansionTile(
            title: Text('5. Normas Técnicas e Regulamentação'),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Seu sistema de energia solar deve seguir as normas técnicas da ABNT e a regulamentação da ANEEL.\n\n'
                  '- **ABNT NBR 16690:** Instalações elétricas de arranjos fotovoltaicos - Requisitos de projeto.\n'
                  '- **Resolução Normativa ANEEL nº 1.000/2021:** Estabelece as regras para a micro e minigeração distribuída.'
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
