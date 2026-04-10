#!/usr/bin/env ruby

log_file = "./access.log"
blacklist_file = "blacklist.txt"
report_file = "ips_suspeitos.txt"

# Carregar blacklist
blacklist = File.readlines(blacklist_file).map(&:strip)

ips_suspeitos = Hash.new(0)

File.foreach(log_file) do |line|
  ip = line.split(' ').first
  if blacklist.include?(ip)
    ips_suspeitos[ip] += 1
  end
end

File.open(report_file, "w") do |file|
  if ips_suspeitos.empty?
    file.puts "Nenhum IP da blacklist encontrado no log."
  else
    file.puts "IPs suspeitos encontrados:"
    ips_suspeitos.each do |ip, count|
      file.puts "#{ip} - #{count} tentativas"
    end
  end
end

puts "Verificação concluída. Relatório em #{report_file}"