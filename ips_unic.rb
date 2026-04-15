 
# Script que permite criar um ficheiro com os endereços IP distintos de um ficheiro access.log
# Permite também agrupar, contar e analisar a frequência dos IPs
# Formador: António Pereira

require 'net/http'
require 'json'
=begin
# Ler o conteúdo do ficheiro de log e guardar numa variável     File.open
text = File.open('access.log').read             # ideal para ficheiros  pequenos o medianos carga  tudo na memoria permite text.scan


# Extrair todos os endereços IP válidos utilizando uma expressão regular avançada     .scan  procura as Ips do ficheiro
ips = text.scan(/\b(?:25[0-5]|2[0-4]\d|1\d{2}|[1-9]?\d)(?:\.(?:25[0-5]|2[0-4]\d|1\d{2}|[1-9]?\d)){3}\b/x)  #scan devolve sempre um array (vetor)

#ips = text.scan(/\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}/m)     #outras  Exp Regulares  simples  
#ips = text.scan(/\b(?:\d{1,3}\.){3}\d{1,3}\b/)
 
=end 
require 'resolv'
require 'geocoder'

# Array para guardar IPs
ips = []

# Ler ficheiro linha a linha   com   File.foreach   (mais eficiente para logs grandes)
File.foreach('access.log') do |linha|
  encontrados = linha.scan(/\b(?:25[0-5]|2[0-4]\d|1\d{2}|[1-9]?\d)(?:\.(?:25[0-5]|2[0-4]\d|1\d{2}|[1-9]?\d)){3}\b/)
  
  # Adiciona IPs encontrados ao array
  ips.concat(encontrados)
end

 

# -------------------------
# LISTAGEM INICIAL
# -------------------------
=begin
puts "\nLista de IP's:"
puts ips   # Mostra todas as IPs encontradas (incluindo repetidas)
puts

print "Total de ocorrências de IP's: "
puts ips.count
puts
=end




# -------------------------
# FUNÇÃO PARA IDENTIFICAR IPs INTERNOS
# -------------------------

# Função que verifica se um IP pertence a uma rede privada (interna)
def ip_interno?(ip)
  ip.match?(/^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[0-1])\.)/)
end

 

# -------------------------
# FILTRAR IPs EXTERNOS
# -------------------------

# Remover IPs internos (privados  10.x.x.x    192.168.x.x    172.16.x.x até 172.31.x.x),   mantendo apenas IPs externos
ips_externos = ips.reject { |ip| ip_interno?(ip) }
=begin
puts "\nLista de IP's externas:"
puts ips_externos   # Mostra IPs externas (podem repetir)
puts

print "Total de ocorrências de IP's externas: "
puts ips_externos.count
puts
=end


# -------------------------
# IPs ÚNICOS E ORDENADOS
# -------------------------

puts "\nLista de IP's únicas (sem repetição):"
puts ips_externos.uniq
print "\nTotal de IP's únicas: "
puts ips_externos.uniq.count
puts

puts "\nLista de IP's únicas ordenadas:"
puts ips_externos.uniq.sort

print "\nTotal de IP's únicas ordenadas: "
puts ips_externos.uniq.count
puts


# -------------------------
# GUARDAR EM FICHEIRO
# -------------------------

# Criar ficheiro e guardar IPs únicas externas
File.open('ips_unicos.txt', 'w') do |file|
  ips_externos.uniq.each do |ip|
    file.puts ip   # Escreve cada IP numa linha
  end
end

puts "\nFicheiro 'ips_unicos.txt' criado com sucesso!"




# ------------------------- # -------------------------
# PARTE 2 -   Verificação de IPs em Blacklist
# ------------------------- # -------------------------


# Ler ficheiro com IPs únicas
ips_unicos = File.readlines('ips_unicos.txt', chomp: true)

# Ler ficheiro de blacklist
ips_blacklist = File.readlines('blacklist.txt', chomp: true)

puts "\nA verificar IPs na blacklist...\n\n"

encontrado = false

ips_unicos.each do |ip|
  if ips_blacklist.include?(ip)
    
    puts " ### ALERTA: IP suspeito encontrado : #{ip}   ### "
    encontrado = true
  end
end

unless encontrado
  puts " Nenhum IP da blacklist foi encontrado."
end






 # -------------------------
# HOSTNAMES (DNS reverso)
# -------------------------
puts "\n Hostname:"

def resolver_hostname(ip)
  Resolv.getname(ip)
rescue
  "Desconhecido"
end

hostnames = {}
paises = {
  "Portugal" => "PT",
  "Espanha" => "ES",
  "França" => "FR",
  "Alemanha" => "DE",
  "Reino Unido" => "GB",
  "Estados Unidos" => "US",
  "Brasil" => "BR",
  "Canadá" => "CA",
  "China" => "CN",
  "Japão" => "JP",
  "Índia" => "IN",
  "Rússia" => "RU"
}
=begin
ips_unicos.first(15).each do |ip|  # limitar para não ficar lento
  hostnames[ip] = resolver_hostname(ip)
  puts "#{ip} -> #{hostnames[ip]}"
end
ips_unicos = File.readlines('ips_unicos.txt', chomp: true)
 
puts "\nVerificação de países (IPs externas)...\n\n"
 
ips_unicos.each do |ip|
 
  resultados = Geocoder.search(ip)
 
  if resultados.any?
    localizacao = resultados.first
    pais = localizacao.country
    cidade = localizacao.city
    nome = paises[pais]

    puts "#{ip} -> #{nome} (#{cidade})"

    # Mostrar informação
    
    
 
  else
    puts "#{ip} -> localização desconhecida"
  end
end

=end
# -------------------------
# FREQUÊNCIA
# -------------------------
frequencias = ips_externos.tally

# Top 10 IPs
puts "\n Top 10 IPs mais ativos:"
top10 = frequencias.sort_by { |_, count| -count }.first(10)

top10.each do |ip, count|
  puts "#{ip} -> #{count} acessos"
end
def geolocalizar_ip(ip)
  url = URI("http://ip-api.com/json/#{ip}")

  begin
    response = Net::HTTP.get(url)
    data = JSON.parse(response)

    if data["status"] == "success"
      return {
        pais: data["country"],
        cidade: data["city"],
        isp: data["isp"]
      }
    else
      return { pais: "Desconhecido", cidade: "-", isp: "-" }
    end
  rescue
    return { pais: "Erro", cidade: "-", isp: "-" }
  end
end
puts "\n Top 10 IPs com geolocalização:\n"

top10.each do |ip, count|
  geo = geolocalizar_ip(ip)

  puts "#{ip} -> #{count} acessos"
  puts "   País: #{geo[:pais]} | Cidade: #{geo[:cidade]} | ISP: #{geo[:isp]}"
  puts
end

  


=begin

# -------------------------
# AGRUPAMENTO E ANÁLISE
# -------------------------

puts "\nIP's agrupados (group_by):"
ips_agrupados = ips_externos.group_by { |ip| ip }
puts ips_agrupados
puts

puts "\nContagem de ocorrências por IP (tally):"
frequencias = ips_externos.tally
puts frequencias
puts

puts "\nIP's ordenados por frequência (do maior para o menor):"
ordenado_por_frequencia = frequencias.sort_by { |ip, count| -count }
puts ordenado_por_frequencia
puts

puts "\nIP's que aparecem mais do que uma vez:"
repetidos = frequencias.select { |ip, count| count > 1 }
puts repetidos
puts


# -------------------------
# LISTAGEM FORMATADA
# -------------------------

puts "IP's e número de ocorrências:"
frequencias.each do |ip, count|
  puts "#{ip}: #{count}"
end

puts

puts "IP's ordenados do mais frequente para o menos frequente:"
ordenado_por_frequencia.each do |ip, count|
  puts "#{ip}: #{count}"
end
=end

