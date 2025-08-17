
import os
import sys
import requests
import pandas as pd
import psycopg2
from psycopg2.extras import execute_values
from io import StringIO

# URL para o CSV de tarifas homologadas da ANEEL.
# Este link pode mudar e talvez precise ser atualizado no futuro.
ANEEL_DATA_URL = 'https://dadosabertos.aneel.gov.br/dataset/tarifa-homologada-de-distribuidora-de-energia-eletrica/resource/b3c33762-62a7-4549-9556-1934769655a5/download/tarifas-homologadas-distribuidoras-energia-eletrica.csv'

# --- Mapeamentos para normalização dos dados ---

# Mapeia a sigla do agente (distribuidora) para a sigla do estado (UF)
DISTRIBUTOR_TO_STATE = {
    'BOA VISTA': 'RR', 'CEA': 'AP', 'AMAZONAS ENERGIA': 'AM', 'ELETROACRE': 'AC', 'CERON': 'RO', 'EQUATORIAL PA': 'PA', 'CELTINS': 'TO',
    'EQUATORIAL AL': 'AL', 'COELBA': 'BA', 'ENEL CE': 'CE', 'EQUATORIAL MA': 'MA', 'NEOENERGIA COSERN': 'RN', 'NEOENERGIA CELPE': 'PE', 'EQUATORIAL PI': 'PI', 'ENERGISA PB': 'PB', 'ENERGISA SE': 'SE', 'SULGIPE': 'SE',
    'CEB DISTRIBUICAO': 'DF', 'EQUATORIAL GO': 'GO', 'CEMAT': 'MT', 'ENERGISA MS': 'MS',
    'EDP ES': 'ES', 'CEMIG-D': 'MG', 'LIGHT SESA': 'RJ', 'ENEL RJ': 'RJ', 'AMPLA': 'RJ',
    'CPFL PAULISTA': 'SP', 'CPFL PIRATININGA': 'SP', 'CPFL SANTA CRUZ': 'SP', 'ENEL SP': 'SP', 'ELEKTRO': 'SP', 'NEOENERGIA ELEKTRO': 'SP', 'EDP SP': 'SP',
    'COPEL-DIS': 'PR', 'CEEE-D': 'RS', 'RGE SUL': 'RS', 'RGE': 'RS', 'CELESC': 'SC'
}

# Mapeia a classe da ANEEL para um perfil de investimento simplificado
CLASS_TO_PROFILE = {
    'RESIDENCIAL': 'Residencial',
    'RURAL': 'Residencial',
    'COMERCIAL, SERVIÇOS E OUTRAS ATIVIDADES': 'Comercial',
    'INDUSTRIAL': 'Industrial',
    'PODER PÚBLICO': 'Industrial',
    'ILUMINAÇÃO PÚBLICA': 'Industrial',
    'SERVIÇO PÚBLICO': 'Industrial',
    'CONSUMO PRÓPRIO': 'Comercial'
}

def get_db_connection():
    """Cria e retorna uma conexão com o banco de dados usando variáveis de ambiente."""
    try:
        conn = psycopg2.connect(
            dbname=os.getenv('DB_NAME'),
            user=os.getenv('DB_USER'),
            password=os.getenv('DB_PASSWORD'),
            host=os.getenv('DB_HOST'),
            port=os.getenv('DB_PORT')
        )
        return conn
    except psycopg2.OperationalError as e:
        print(f"Erro Crítico: Não foi possível conectar ao banco de dados. Verifique as variáveis de ambiente (DB_HOST, DB_USER, etc.).\nDetalhes: {e}", file=sys.stderr)
        sys.exit(1)

def download_data(url):
    """Baixa os dados da URL fornecida e retorna o conteúdo como texto."""
    print(f"Baixando dados de {url}...")
    try:
        response = requests.get(url, timeout=60)
        response.raise_for_status()  # Lança um erro para códigos de status ruins (4xx ou 5xx)
        print("Download concluído com sucesso.")
        return response.text
    except requests.exceptions.RequestException as e:
        print(f"Erro Crítico: Falha ao baixar os dados da ANEEL.\nDetalhes: {e}", file=sys.stderr)
        sys.exit(1)

def process_data(csv_content):
    """Processa o conteúdo do CSV usando Pandas e retorna um DataFrame limpo."""
    print("Processando dados com Pandas...")
    # Usar StringIO para ler o conteúdo do texto como se fosse um arquivo
    data = StringIO(csv_content)
    
    # Ler o CSV com o encoding correto e separador
    df = pd.read_csv(data, encoding='latin-1', sep=';')

    # Renomear colunas para corresponder ao esquema do banco de dados
    df.rename(columns={
        'SigAgente': 'distribuidora',
        'DscClasse': 'classe',
        'DscModalidadeTarifaria': 'modalidade',
        'VlrTUSD': 'tarifa_tusd',
        'VlrTE': 'tarifa_te',
        'DatInicioVigencia': 'inicio_vigencia',
        'DatFimVigencia': 'fim_vigencia'
    }, inplace=True)

    # Mapear para estado e perfil
    df['estado'] = df['distribuidora'].map(DISTRIBUTOR_TO_STATE).fillna('OUTROS')
    df['perfil_investimento'] = df['classe'].str.upper().map(CLASS_TO_PROFILE).fillna('Outros')

    # Converter colunas de tarifa para numérico, tratando erros e dividindo por 1000 (de MWh para kWh)
    for col in ['tarifa_tusd', 'tarifa_te']:
        df[col] = pd.to_numeric(df[col].str.replace(',', '.'), errors='coerce') / 1000

    # Calcular tarifa total
    df['tarifa_total'] = df['tarifa_tusd'] + df['tarifa_te']

    # Converter colunas de data
    df['inicio_vigencia'] = pd.to_datetime(df['inicio_vigencia'], errors='coerce')
    df['fim_vigencia'] = pd.to_datetime(df['fim_vigencia'], errors='coerce')

    # Selecionar e reordenar colunas para corresponder à tabela do banco de dados
    final_columns = [
        'distribuidora', 'estado', 'perfil_investimento', 'classe', 'modalidade',
        'tarifa_te', 'tarifa_tusd', 'tarifa_total', 'inicio_vigencia', 'fim_vigencia'
    ]
    df_final = df[final_columns].copy()
    
    # Remover linhas onde datas essenciais ou tarifas são nulas após a conversão
    df_final.dropna(subset=['inicio_vigencia', 'fim_vigencia', 'tarifa_total'], inplace=True)
    
    print(f"Processamento concluído. {len(df_final)} registros válidos encontrados.")
    return df_final

def update_database(conn, df):
    """Limpa a tabela TarifasANEEL e insere os novos dados do DataFrame."""
    print("Iniciando atualização do banco de dados...")
    with conn.cursor() as cursor:
        # Limpar a tabela antiga
        print("Limpando a tabela TarifasANEEL...")
        cursor.execute("TRUNCATE TABLE TarifasANEEL RESTART IDENTITY;")
        
        # Preparar dados para inserção
        print(f"Inserindo {len(df)} novos registros...")
        # Converte o DataFrame para uma lista de tuplas
        data_tuples = [tuple(x) for x in df.to_numpy()]
        
        # Define a query de inserção
        query = """
            INSERT INTO TarifasANEEL (
                distribuidora, estado, perfil_investimento, classe, modalidade, 
                tarifa_te, tarifa_tusd, tarifa_total, inicio_vigencia, fim_vigencia
            ) VALUES %s
        """
        
        # Executa a inserção em massa
        execute_values(cursor, query, data_tuples)
        
        # Confirma a transação
        conn.commit()
        print("Banco de dados atualizado com sucesso.")

if __name__ == "__main__":
    print("--- INICIANDO SCRIPT DE ATUALIZAÇÃO DE TARIFAS ANEEL ---")
    csv_content = download_data(ANEEL_DATA_URL)
    processed_df = process_data(csv_content)
    
    db_conn = get_db_connection()
    if db_conn:
        update_database(db_conn, processed_df)
        db_conn.close()
    print("--- SCRIPT FINALIZADO ---")
