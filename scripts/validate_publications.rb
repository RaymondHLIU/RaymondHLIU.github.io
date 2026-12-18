#!/usr/bin/env ruby

require "yaml"

ROOT = File.expand_path("..", __dir__)
FULL_LIST_PATH = File.join(ROOT, "_data", "publications.yml")
SELECTED_PATH = File.join(ROOT, "_data", "selected_publications.yml")

def normalize_title(title)
  title.downcase.gsub(/[^a-z0-9]+/, " ").strip
end

full_data = YAML.load_file(FULL_LIST_PATH)
selected_themes = YAML.load_file(SELECTED_PATH)
full_groups = full_data.fetch("groups")
full_citations = full_groups.flat_map { |group| group.fetch("papers") }
selected_papers = selected_themes.flat_map { |theme| theme.fetch("papers") }
errors = []

# The homepage update hook uses the publication list itself as its queue.
# Keep CI offline; the editing assistant checks public candidates (AGENTS.md).
papers_2027 = full_groups.find { |group| group["year"].to_s == "2027" }.fetch("papers")
batch = ["MCMem:", "Vision-Language Models as End-to-End", "EvolveLight:",
         "VibeWorlding:", "TrafficClaw:", "DispatchEvolve:", "ProfiLLM:"]
positions = batch.map do |key|
  matches = papers_2027.each_index.select { |i| papers_2027[i].include?(key) }
  unless matches.size == 1
    errors << "#{key} expected one 2027 entry, found #{matches.size}"
    next
  end

  citation = papers_2027[matches.first]
  errors << "#{key} missing Hao Liu's corresponding-author mark" unless citation.include?('Hao Liu\*')
  matches.first
end.compact
errors << "December 2026 acceptance order changed" unless positions == positions.sort

papers_2027.each do |paper|
  next unless paper.start_with?("**[ICLR]**") && batch.first(3).any? { |key| paper.include?(key) }
  next if paper.match?(%r{\[[^\]]+\]\((?:https?://|/)[^)]+\)})

  puts "Pending paper link: #{paper}"
end

full_links = {}
full_citations.each do |citation|
  if citation.match?(/(?:[.?!)]\s+|\()accepted\s+(?:to|at|by|for)\b/i)
    errors << "Use a proceedings citation, not an acceptance announcement: #{citation[0, 90]}"
  end
  if citation.start_with?("**[ICLR]**", "**[KDD]**", "**[VLDB]**") &&
     citation.include?("(to appear)") && !citation.match?(/In Proceedings of .+, \d{4} \(to appear\)\.\z/)
    errors << "Expected proceedings, year and (to appear) for forthcoming paper: #{citation[0, 90]}"
  end

  citation.scan(/\[([^\]]+)\]\(([^)]+)\)/).each do |title, url|
    full_links[normalize_title(title)] = url
  end
end

selected_papers.each do |paper|
  label = paper.fetch("short_title", paper.fetch("title"))
  full_title = paper.fetch("full_list_title", paper.fetch("title"))
  full_url = full_links[normalize_title(full_title)]

  errors << "#{label}: missing from full publication list" unless full_url
  if full_url && full_url != paper.fetch("url")
    errors << "#{label}: Paper URL differs between selected and full lists"
  end

  %w[image bibtex].each do |field|
    path = paper[field]
    errors << "#{label}: missing #{field}" unless path
    errors << "#{label}: #{field} file not found at #{path}" if path && !File.exist?(File.join(ROOT, path.delete_prefix("/")))
  end

  if paper["bibtex"]
    bibtex_path = File.join(ROOT, paper["bibtex"].delete_prefix("/"))
    if File.exist?(bibtex_path)
      bibtex = File.read(bibtex_path)
      bibtex_title = bibtex[/^\s*title\s*=\s*\{(.*)\},?\s*$/i, 1]
      if bibtex_title.nil?
        errors << "#{label}: BibTeX title is missing or split across lines"
      elsif normalize_title(bibtex_title.delete("{}")) != normalize_title(paper.fetch("title"))
        errors << "#{label}: title differs between selected card and BibTeX"
      end
    end
  end

  supplemental_labels = Array(paper["links"]).map { |link| link.fetch("label") }
  errors << "#{label}: Paper belongs in the primary url field, not supplemental links" if supplemental_labels.include?("Paper")
  errors << "#{label}: duplicate supplemental link labels" unless supplemental_labels.uniq.size == supplemental_labels.size
end

errors << "Duplicate selected-publication titles" unless selected_papers.map { |paper| normalize_title(paper.fetch("title")) }.uniq.size == selected_papers.size
errors << "Duplicate publication theme IDs" unless selected_themes.map { |theme| theme.fetch("id") }.uniq.size == selected_themes.size

unless errors.empty?
  warn errors.map { |error| "- #{error}" }.join("\n")
  exit 1
end

code_links = selected_papers.sum do |paper|
  Array(paper["links"]).count { |link| link.fetch("label") == "Code" }
end

puts "Validated #{full_citations.size} full-list publications across #{full_groups.size} year groups."
puts "Validated #{selected_papers.size} selected publications, #{selected_papers.size} BibTeX files, and #{code_links} code links."
