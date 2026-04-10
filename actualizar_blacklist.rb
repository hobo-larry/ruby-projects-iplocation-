#!/usr/bin/env ruby

require 'open-uri'
require 'set' 

# URLs de exemplo (substitua por feeds reais)
feeds = [
  "https://raw.githubusercontent.com/stamparm/ipsum/master/ipsum.txt", # Lista de IPs maliciosos pública
  "https://www.spamhaus.org/drop/drop.txt"
]

blacklist_file = "blacklist.txt"
ips_set = Set.new

feeds.each do |url|
  begin
    puts "Baixando: #{url}"
    URI.open(url).each_line do |line|
      line.strip!
      # Pula linhas vazias ou comentários
      next if line.empty? || line.start_with?('#')
      ips_set << line
    end
  rescue => e
    puts "Erro ao baixar #{url}: #{e.message}"
  end
end

# Salvar blacklist
File.open(blacklist_file, "w") do |file|
  ips_set.each { |ip| file.puts ip }
end

puts "Blacklist atualizada com #{ips_set.size} IPs."