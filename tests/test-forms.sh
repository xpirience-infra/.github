#!/usr/bin/env bash
# Checks the org issue forms and the agent guide against the issue model.
# Usage: bash tests/test-forms.sh   (from the repo root)
set -uo pipefail
cd "$(dirname "$0")/.."

ruby -ryaml - <<'RUBY'
DIR = ".github/ISSUE_TEMPLATE"
FORMS = {
  "bug.yml"     => ["Bug",     ["Problem", "Steps to reproduce", "Expected", "Actual", "Environment", "Acceptance criteria", "Related"]],
  "feature.yml" => ["Feature", ["Problem", "Proposal", "Acceptance criteria", "Out of scope", "Related"]],
  "epic.yml"    => ["Epic",    ["Goal", "Repos", "Definition of done"]],
  "task.yml"    => ["Task",    ["Goal", "Acceptance criteria", "Related"]],
}
REQUIRED = ["Problem", "Goal", "Acceptance criteria", "Definition of done"]
fails = []
fail = ->(f, msg) { fails << "FAIL #{f}: #{msg}" }

guide = File.exist?("docs/issues.md") ? File.read("docs/issues.md") : nil
fail.("docs/issues.md", "missing") unless guide

FORMS.each do |file, (type, headings)|
  path = File.join(DIR, file)
  unless File.exist?(path)
    fail.(file, "missing"); next
  end
  form = begin
    YAML.safe_load(File.read(path))
  rescue => e
    fail.(file, "invalid YAML: #{e.message}"); next
  end
  fail.(file, "no name") if form["name"].to_s.empty?
  fail.(file, "no description") if form["description"].to_s.empty?
  fail.(file, "type is #{form['type'].inspect}, want #{type}") unless form["type"] == type
  fail.(file, "projects is #{form['projects'].inspect}") unless form["projects"] == ["xpirience-infra/1"]
  fields = (form["body"] || []).reject { |b| b["type"] == "markdown" }
  labels = fields.map { |b| b.dig("attributes", "label") }
  fail.(file, "headings #{labels.inspect}, want #{headings.inspect}") unless labels == headings
  ids = fields.map { |b| b["id"] }
  fail.(file, "every field needs a unique id") if ids.include?(nil) || ids.uniq.size != ids.size
  fields.each do |b|
    label = b.dig("attributes", "label")
    required = b.dig("validations", "required") == true
    if REQUIRED.include?(label) && !required
      fail.(file, "#{label} must be required")
    elsif label == "Related" && required
      fail.(file, "Related must be optional")
    end
  end
  if guide
    # Forms render each field as "### <label>", so the guide's bodies use "### <heading>".
    section = guide[/^## #{type} body$.*?(?=^## |\z)/m]
    if section.nil?
      fail.("docs/issues.md", "no '## #{type} body' section")
    else
      found = section.scan(/^### (.+)$/).flatten
      fail.("docs/issues.md", "'## #{type} body' headings #{found.inspect}, want #{headings.inspect}") unless found == headings
    end
  end
end

config = File.join(DIR, "config.yml")
if File.exist?(config)
  c = YAML.safe_load(File.read(config))
  fail.("config.yml", "blank_issues_enabled must be false") unless c["blank_issues_enabled"] == false
  links = c["contact_links"] || []
  fail.("config.yml", "needs one contact link to docs/issues.md") unless links.size == 1 && links[0]["url"].to_s.end_with?("docs/issues.md")
else
  fail.("config.yml", "missing")
end

# The repo is public: examples use placeholders, never a real repo of the org.
Dir.glob(["README.md", "docs/**/*.md", ".github/**/*.yml", "tests/*", "scripts/*"]).each do |f|
  File.read(f).scan(%r{(?<!orgs/)xpirience-infra/([A-Za-z.][A-Za-z0-9._-]*)}).flatten.uniq.each do |repo|
    fail.(f, "names repo #{repo}; use xpirience-infra/<repo>") unless [".github", "app-one", "old-archived"].include?(repo)
  end
end
epic = File.join(DIR, "epic.yml")
if File.exist?(epic)
  repos = YAML.safe_load(File.read(epic))["body"].find { |b| b["id"] == "repos" }
  lines = repos.dig("attributes", "placeholder").to_s.lines.map(&:strip).reject(&:empty?)
  fail.("epic.yml", "Repos placeholder must use <repo>, not real names") unless lines.all? { |l| l.start_with?("- <") }
end

if fails.empty?
  puts "OK"
else
  puts fails
  exit 1
end
RUBY
