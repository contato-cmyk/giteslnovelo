import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.0.0'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: req.headers.get('Authorization')! } } }
    )

    const { pathname, searchParams } = new URL(req.url);
    const pathSegments = pathname.split('/').filter(segment => segment.length > 0);

    // A URL da função será algo como /functions/v1/calculator-lookups
    // Queremos a parte depois de /v1/, que seria o nosso endpoint
    const endpoint = pathSegments[pathSegments.length - 1];

    let data, error;

    switch (endpoint) {
      case 'all-distributors':
        // Retorna uma lista única de todas as distribuidoras
        ({ data, error } = await supabaseClient
          .from('tarifas_aneel')
          .select('distribuidora', { distinct: true })
          .order('distribuidora', { ascending: true }));
        data = data ? data.map(row => row.distribuidora) : [];
        break;
      case 'tariff-groups':
        const tgDistributor = searchParams.get('distributor');
        if (!tgDistributor) {
          return new Response(JSON.stringify({ error: 'Distribuidora é obrigatória.' }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' }, status: 400 });
        }
        // Lógica para buscar grupos tarifários com base na distribuidora
        ({ data, error } = await supabaseClient
          .from('tarifas_aneel')
          .select('classe', { distinct: true })
          .eq('distribuidora', tgDistributor)
          .order('classe', { ascending: true }));
        data = data ? data.map(row => row.classe) : [];
        break;
      case 'aneel-tariff':
        const atDistributor = searchParams.get('distributor');
        const atTariffGroup = searchParams.get('tariffGroup');
        if (!atDistributor || !atTariffGroup) {
          return new Response(JSON.stringify({ error: 'Distribuidora e grupo tarifário são obrigatórios.' }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' }, status: 400 });
        }
        // Lógica para buscar a tarifa mais recente para a distribuidora e grupo
        ({ data, error } = await supabaseClient
          .from('tarifas_aneel')
          .select('tarifa_te, tarifa_tusd')
          .eq('distribuidora', atDistributor)
          .eq('classe', atTariffGroup)
          .order('inicio_vigencia', { ascending: false })
          .limit(1));
        data = data && data.length > 0 ? data[0] : null;
        break;
      case 'solar-irradiation':
        const lat = searchParams.get('lat');
        const lon = searchParams.get('lon');
        if (!lat || !lon) {
          return new Response(JSON.stringify({ error: 'Latitude e longitude são obrigatórias.' }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' }, status: 400 });
        }
        // Chamar API externa para irradiação solar
        const apiUrl = `https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}&daily=shortwave_radiation_sum&timezone=America/Sao_Paulo`;
        const apiResponse = await fetch(apiUrl);
        const apiData = await apiResponse.json();
        if (apiResponse.ok) {
          const dailyRadiation = apiData.daily.shortwave_radiation_sum;
          const averageRadiationMJ = dailyRadiation.reduce((a, b) => a + b, 0) / dailyRadiation.length;
          const averageRadiationKWh = averageRadiationMJ * 0.277778; // Convert MJ/m² to kWh/m²
          data = { average_daily_radiation_kwh: parseFloat(averageRadiationKWh.toFixed(2)) };
        } else {
          throw new Error(apiData.reason || 'Erro ao buscar dados de irradiação solar.');
        }
        break;
      default:
        return new Response(JSON.stringify({ error: 'Endpoint não encontrado.' }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' }, status: 404 });
    }

    if (error) {
      console.error(error);
      throw error;
    }

    // Formata a resposta em um objeto com a chave apropriada que o frontend espera
    let responsePayload;
    switch (endpoint) {
      case 'all-distributors':
        responsePayload = { distributors: data };
        break;
      case 'tariff-groups':
        responsePayload = { tariffGroups: data };
        break;
      case 'aneel-tariff':
        responsePayload = data ? { te: data.tarifa_te || 0, tusd: data.tarifa_tusd || 0 } : { te: 0, tusd: 0 };
        break;
      case 'solar-irradiation':
        responsePayload = data; // Já está no formato { average_daily_radiation_kwh: ... }
        break;
      default:
        responsePayload = data;
        break;
    }

    return new Response(JSON.stringify(responsePayload), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 200,
    });

  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 400,
    })
  }
})
