import csv
import json
from datetime import datetime

def process_aneel_data(input_csv_path, output_json_path):
    print("Iniciando o processamento de dados ANEEL...")
    tariffs_data = {}
    latest_tariffs = {}

    distributor_to_state = {
        # Região Norte
        "BOA VISTA": "RR",
        "CEA": "AP",
        "AMAZONAS ENERGIA": "AM",
        "ELETROACRE": "AC",
        "CERON": "RO",
        "EQUATORIAL PA": "PA",
        "CELTINS": "TO",

        # Região Nordeste
        "EQUATORIAL AL": "AL",
        "COELBA": "BA",
        "ENEL CE": "CE",
        "EQUATORIAL MA": "MA",
        "NEOENERGIA COSERN": "RN",
        "NEOENERGIA CELPE": "PE",
        "EQUATORIAL PI": "PI",
        "ENERGISA PB": "PB",
        "ENERGISA SE": "SE",
        "SULGIPE": "SE",

        # Região Centro-Oeste
        "CEB DISTRIBUICAO": "DF",
        "EQUATORIAL GO": "GO",
        "CEMAT": "MT",
        "ENERGISA MS": "MS",

        # Região Sudeste
        "EDP ES": "ES",
        "CEMIG-D": "MG",
        "LIGHT SESA": "RJ",
        "ENEL RJ": "RJ",
        "AMPLA": "RJ",
        "CPFL PAULISTA": "SP", "CPFL PIRATININGA": "SP", "CPFL SANTA CRUZ": "SP",
        "ENEL SP": "SP", "ELEKTRO": "SP", "NEOENERGIA ELEKTRO": "SP",
        "ENEL DISTRIBUICAO SAO PAULO": "SP", "CPFL JAGUARI": "SP",
        "CPFL LESTE PAULI": "SP", "CPFL MOCOCA": "SP", "CPFL SUL PAULIST": "SP",
        "CPFL Santa Cruz": "SP",
        "EDP SP": "SP",
        "CEMIRIM": "SP", "CERRP": "SP", "CFLO": "SP",

        # Região Sul
        "COPEL-DIS": "PR",
        "CEEE-D": "RS",
        "RGE SUL": "RS",
        "RGE": "RS",
        "CELESC": "SC",
        "CERAL ANITÁPOLIS": "SC", "CERAL ARARUAMA": "SC", "CERAL-DIS": "SC",
        "CERBRANORTE": "SC", "CERCI": "SC", "CERCOS": "SC", "CEREJ": "SC",
        "CERFOX": "SC", "CERGAL": "SC", "CERGAPA": "SC", "CERGRAL": "SC",
        "CERILUZ": "SC", "CERIM": "SC", "CERIPa": "SC", "CERIS": "SC",
        "CERMC": "SC", "CERMISSÕES": "SC", "CERMOFUL": "SC", "CERNHE": "SC",
        "CERPALO": "SC", "CERPRO": "SC", "CERR": "SC", "CERSAD DISTRIBUI": "SC",
        "CERSUL": "SC", "CERTAJA": "SC", "CERTEL ENERGIA": "SC", "CERTHIL": "SC",
        "CERTREL": "SC", "CERVAM": "SC", "CETRIL": "SC", "CHESP": "SC",
        "CNEE": "SC", "COCEL": "SC", "CODESAM": "SC", "COOPERA": "SC",
        "COOPERALIANÇA": "SC", "COOPERCOCAL": "SC", "COOPERLUZ": "SC", "COOPERMILA": "SC",
        "COOPERNORTE": "SC", "COOPERSUL": "SC", "COOPERZEM": "SC", "COORSEL": "SC",
        "COPREL": "SC", "CRELUZ-D": "SC", "DCELT": "SC", "DEMEI": "SC",
        "DMED": "SC", "EAC": "SC", "EBO": "SC", "EDEVP": "SC",
        "EFLJC": "SC", "EFLUL": "SC", "ELETROCAR": "SC", "ELETROPAULO": "SC",
        "ELFSM": "SC", "EMS": "SC", "ERO": "SC", "ESE": "SC",
        "ESS": "SC", "ETO": "SC", "HIDROPAN": "SC", "MESA": "SC",
        "MUXENERGIA": "SC", "PACTO ENERGIA PR": "SC", "UHENPAL": "SC",
        "CASTRO-DIS": "PR", "CEDRAP": "PR", "CEDRI": "PR", "CEGERO": "PR",
        "CEJAMA": "PR", "CELETRO": "PR", "CEPRAG": "PR",
    }

    # Mapping of ANEEL classes to simplified investment profiles
    class_to_profile = {
        "RESIDENCIAL": "Residencial",
        "RURAL": "Residencial",
        "ILUMINAÇÃO PÚBLICA": "Industrial",
        "NÃO SE APLICA": "Comercial", # Mapped to Comercial profile
        # Add other mappings if needed, based on actual data in DscClasse
        # For now, we will only map the classes found in the CSV
    }

    with open(input_csv_path, mode='r', encoding='latin-1') as infile:
        reader = csv.reader(infile, delimiter=';')
        header = [h.strip() for h in next(reader)]

        try:
            idx_distribuidora = header.index('SigAgente')
            idx_classe = header.index('DscClasse')
            idx_modalidade = header.index('DscModalidadeTarifaria') # New index
            idx_tuso = header.index('VlrTUSD')
            idx_te = header.index('VlrTE')
            idx_inicio_vigencia = header.index('DatInicioVigencia')
            idx_fim_vigencia = header.index('DatFimVigencia')
        except ValueError as e:
            print(f"Erro: Coluna não encontrada no cabeçalho do CSV: {e}")
            print(f"Cabeçalho encontrado: {header}")
            return

        for row in reader:
            if not row or len(row) <= max(idx_distribuidora, idx_classe, idx_modalidade, idx_tuso, idx_te, idx_inicio_vigencia, idx_fim_vigencia):
                continue

            distribuidora = row[idx_distribuidora].strip()
            if distribuidora not in distributor_to_state:
                distributor_to_state[distribuidora] = "OUTROS"

            classe = row[idx_classe].strip().upper()
            modalidade = row[idx_modalidade].strip()
            vlr_tuso_str = row[idx_tuso].strip().replace(',', '.')
            vlr_te_str = row[idx_te].strip().replace(',', '.')
            inicio_vigencia_str = row[idx_inicio_vigencia].strip()
            fim_vigencia_str = row[idx_fim_vigencia].strip()

            try:
                vlr_tuso_mwh = float(vlr_tuso_str)
                vlr_te_mwh = float(vlr_te_str)
                
                vlr_tuso_kwh = vlr_tuso_mwh / 1000
                vlr_te_kwh = vlr_te_mwh / 1000

                inicio_vigencia = datetime.strptime(inicio_vigencia_str, '%Y-%m-%d')
                fim_vigencia = datetime.strptime(fim_vigencia_str, '%Y-%m-%d')
                current_date = datetime.now()

                tariff_entry = {
                    "te": round(vlr_te_kwh, 4),
                    "tusd": round(vlr_tuso_kwh, 4),
                    "distribuidora": distribuidora,
                    "classe": classe,
                    "modalidade": modalidade,
                    "inicio_vigencia": inicio_vigencia_str,
                    "fim_vigencia": fim_vigencia_str
                }

                state_uf = distributor_to_state.get(distribuidora, "OUTROS")
                profile = class_to_profile.get(classe, "Outros")

                if state_uf not in tariffs_data:
                    tariffs_data[state_uf] = {}
                
                if profile not in tariffs_data[state_uf]:
                    tariffs_data[state_uf][profile] = []

                # Store all tariffs, and keep track of the latest one
                if inicio_vigencia <= current_date <= fim_vigencia:
                    tariffs_data[state_uf][profile].append(tariff_entry)
                else:
                    # Keep track of the latest expired tariff
                    key = (state_uf, profile, distribuidora, classe, modalidade)
                    if key not in latest_tariffs or fim_vigencia > latest_tariffs[key]['fim_vigencia']:
                        latest_tariffs[key] = {
                            'tariff': tariff_entry,
                            'fim_vigencia': fim_vigencia
                        }

            except ValueError as e:
                print(f"Aviso: Erro ao processar valores na linha: {row}. Erro: {e}")
                continue

    # Add the most recent expired tariff if no active one was found
    for (state_uf, profile, distribuidora, classe, modality), data in latest_tariffs.items():
        if not any(t['distribuidora'] == distribuidora and t['classe'] == classe and t['modalidade'] == data['tariff']['modalidade'] for t in tariffs_data.get(state_uf, {}).get(profile, [])):
            if state_uf not in tariffs_data:
                tariffs_data[state_uf] = {}
            if profile not in tariffs_data[state_uf]:
                tariffs_data[state_uf][profile] = []
            tariffs_data[state_uf][profile].append(data['tariff'])

    with open(output_json_path, mode='w', encoding='utf-8') as outfile:
        json.dump(tariffs_data, outfile, indent=2, ensure_ascii=False)

    print(f"Dados processados e salvos em {output_json_path}")

    # Print summary of processed data
    print("\n--- RESUMO DOS DADOS PROCESSADOS ---")
    with open(output_json_path, mode='r', encoding='utf-8') as infile:
        tariffs_data = json.load(infile)

    for state, profiles in tariffs_data.items():
        print(f"Estado: {state}")
        for profile, distributors_data in profiles.items():
            print(f"  Perfil: {profile}")
            # distributors_data is now a list of tariffs, not a dict of distributors
            unique_distributors = set(t['distribuidora'] for t in distributors_data)
            for dist in sorted(list(unique_distributors)):
                tariffs_count = sum(1 for t in distributors_data if t['distribuidora'] == dist)
                print(f"    Distribuidora: {dist} - {tariffs_count} tarifas encontradas")
    print("--- FIM DO RESUMO ---")

if __name__ == "__main__":
    input_file = "C:/Users/igord/Documents/esl-novelo/backend/data/tarifas-homologadas-distribuidoras-energia-eletrica.csv"
    output_file = "C:/Users/igord/Documents/esl-novelo/backend/data/aneel_tariffs.json"
    process_aneel_data(input_file, output_file)