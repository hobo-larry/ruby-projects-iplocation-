# ============================================
# Script: Geolocalização de IPs em logs de compras     TAREFA 4
# Autor: Aula prática Antonio Pereira
# Objetivo:
#   - Ler ficheiro de log (loja.log)
#   - Extrair IPs públicos
#   - Obter país e cidade via API de geolocalização
#   - Mostrar alerta para países suspeitos (RU, CN)            
# ============================================
#   - Extras: IPs únicos ordenados, ficheiro de alertas,
#             múltiplas compras em menos de 1 minuto
# ============================================
 
require 'geocoder'
require 'time'
 
# ===============================
# Configuração da API Geocoder
# ===============================
Geocoder.configure(
  timeout: 10,      # tempo máximo de espera (segundos)
  lookup: :ipapi    # API utilizada
)
 
# ===============================
# Hash com países (fallback)
# ===============================
paises = {
  "IT" => "Itália",
  "SA" => "Arábia Saudita",
  "US" => "Estados Unidos",
  "ES" => "Espanha",
  "RU" => "Rússia",
  "CN" => "China",
  # IPs específicos que queremos garantir que disparem alerta
  "185.45.12.34" => "Rússia",
  "91.108.4.55"  => "Rússia",
  "36.152.44.95" => "China"
}
 
# ===============================
# Configurações do log
# ===============================
LOG_FILE = './iplocationloja/loja.log'
IP_REGEX = /
  \b
  (?:25[0-5]|2[0-4]\d|1\d{2}|[1-9]?\d)
  (?:\.(?:25[0-5]|2[0-4]\d|1\d{2}|[1-9]?\d)){3}
  \b
/x
ALERT_FILE = 'alertas.txt'    # ficheiro para alertas
 
abort "Erro: ficheiro #{LOG_FILE} não encontrado!" unless File.exist?(LOG_FILE)
 
# ===============================
# Inicializações
# ===============================
cache = {}                     # cache para não repetir chamadas à API
ips_encontrados = []           # array para guardar todos os IPs únicos
paises_suspeitos = ["RU", "CN"]  # países que disparam alerta
ultimas_compras = {}           # IP => tempo da última compra para detectar múltiplas compras rápidas
 
# Limpar ou criar ficheiro de alertas
File.open(ALERT_FILE, 'w') { |f| f.puts "Aviso de compras suspeitas\n\n" }
 
# ===============================
# Ler log linha a linha
# ===============================
  File.foreach(LOG_FILE).with_index(1) do |line, nlinha|
  
    # Filtrar apenas linhas de compra
    next unless line.include?("COMPRA")
  
    # Encontrar todos os IPs na linha
    line.scan(IP_REGEX).each do |ip|  
  
      # Ignorar IPs privados
      next if ip.start_with?('10.', '192.168.', '172.') || ip == '127.0.0.1'
  
      # Guardar IPs para ordenação futura
      ips_encontrados << ip unless ips_encontrados.include?(ip)
  
      # ===============================
      # Consultar API ou cache
      # ===============================
      loc = cache[ip]
      unless loc
        begin
          results = Geocoder.search(ip)
          loc = results.first if results.any?
          cache[ip] = loc
        rescue
          warn "Linha #{nlinha}: erro API para #{ip}"
          loc = nil
        end
      end
  
      # ===============================
      # Obter país e cidade
      # ===============================
      codigo = loc&.country_code&.upcase
      country = paises[codigo] || loc&.country || paises[ip] || "Desconhecido"
      city = loc&.city || "—"
  
      # ===============================
      # OUTPUT para consola
      # ===============================
      puts "\nLinha #{nlinha}"
      puts "IP: #{ip}"
      puts "País: #{codigo} - #{country}"
      puts "Cidade: #{city}"
      puts "Log: #{line.strip}"
  
      alerta = false
  
  # ===============================
  # ALERTA para países suspeitos com hash de fallback
  # ===============================
  # Primeiro verifica se IP está no hash de países "especiais"
  codigo_hash = paises[ip] ? paises.key(paises[ip]) : codigo
  if paises_suspeitos.include?(codigo_hash) || paises_suspeitos.include?(codigo)
    alerta = true
    puts "  *** ALERTA: Compra proveniente de país suspeito! ***"
  
    # Guardar alerta no ficheiro
    File.open(ALERT_FILE, 'a') do |f|
      f.puts "Linha #{nlinha}: #{ip} - #{country} - #{city}"
      f.puts "Log: #{line.strip}"
      f.puts "--------------------------------------"
    end
  end

    # ===============================
    # DETEÇÃO DE MÚLTIPLAS COMPRAS RÁPIDAS
    # ===============================
    # Converte timestamp do log para Time
    timestamp_str = line.split.first + " " + line.split[1]
    timestamp = Time.parse(timestamp_str)                         # da  diretamente  dato  tipo TIME
 
    if ultimas_compras[ip]
      delta = timestamp - ultimas_compras[ip]
      if delta < 60  # menos de 1 minuto
        alerta = true
        puts "  *** ALERTA: Compra múltipla em menos de 1 minuto! (#{delta.round}s) ***"
        File.open(ALERT_FILE, 'a') do |f|
          f.puts "Linha #{nlinha}: Compra múltipla rápida - #{ip} - #{country} - #{city}"
          f.puts "Log: #{line.strip}"
          f.puts "--------------------------------------"
        end
      end
    end
 
    # Atualiza última compra
    ultimas_compras[ip] = timestamp
 
    puts "--------------------------------------"
  end
end
 
# ===============================
# EXTRA: Ordenar IPs encontrados
# ===============================
puts "\nTodos os IPs encontrados (ordenados e únicos):"
ips_encontrados.sort_by { |ip| ip.split('.').map(&:to_i) }.each { |ip| puts ip }