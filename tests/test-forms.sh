#!/usr/bin/env bash
# Checks the org issue forms and the agent guide against the issue model.
# Usage: bash tests/test-forms.sh   (from the repo root)
set -uo pipefail
cd "$(dirname "$0")/.."

ruby -ryaml - <<'RUBY'
DIR = ".github/ISSUE_TEMPLATE"
# file => [issue type, headings in order, section title in docs/issues.md]
FORMS = {
  "bug.yml"      => ["Bug",     ["Problem", "Context", "Steps to reproduce", "Expected", "Actual", "Environment", "Proposed fix", "Acceptance criteria", "Related"], "Bug"],
  "feature.yml"  => ["Feature", ["Problem", "Context", "Proposal", "Acceptance criteria", "Out of scope", "Related"], "Feature"],
  "epic.yml"     => ["Epic",    ["Goal", "Context", "Repos", "Definition of done"], "Epic"],
  "task.yml"     => ["Task",    ["Goal", "Context", "Acceptance criteria", "Related"], "Task"],
  "decision.yml" => ["Task",    ["Question", "Context", "Options", "Decided by", "Decision", "Related"], "Decision"],
}
REQUIRED = ["Problem", "Goal", "Question", "Actual", "Environment", "Proposal", "Options", "Decided by", "Acceptance criteria", "Definition of done"]
OPTIONAL = ["Context", "Steps to reproduce", "Expected", "Proposed fix", "Out of scope", "Repos", "Decision", "Related"]
fails = []
fail = ->(f, msg) { fails << "FAIL #{f}: #{msg}" }

guide = File.exist?("docs/issues.md") ? File.read("docs/issues.md") : nil
fail.("docs/issues.md", "missing") unless guide

FORMS.each do |file, (type, headings, title)|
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
    elsif OPTIONAL.include?(label) && required
      fail.(file, "#{label} must be optional")
    elsif !REQUIRED.include?(label) && !OPTIONAL.include?(label)
      fail.(file, "#{label} is neither required nor optional in the test")
    end
  end
  if guide
    # Forms render each field as "### <label>", so the guide's bodies use "### <heading>".
    section = guide[/^## #{title} body$.*?(?=^## |\z)/m]
    if section.nil?
      fail.("docs/issues.md", "no '## #{title} body' section")
    else
      found = section.scan(/^### (.+)$/).flatten
      fail.("docs/issues.md", "'## #{title} body' headings #{found.inspect}, want #{headings.inspect}") unless found == headings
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
  body = YAML.safe_load(File.read(epic))["body"]
  repos = body.find { |b| b["id"] == "repos" }
  lines = repos.dig("attributes", "placeholder").to_s.lines.map(&:strip).reject(&:empty?)
  fail.("epic.yml", "Repos placeholder must use <repo>, not real names") unless lines.all? { |l| l.start_with?("- <") }
  # Definition of done lists the issues to validate, one checkbox each.
  done = body.find { |b| b["id"] == "done" }
  lines = done.dig("attributes", "placeholder").to_s.lines.map(&:strip).reject(&:empty?)
  fail.("epic.yml", "Definition of done placeholder must list issues: '- [ ] xpirience-infra/<repo>#...'") unless lines.any? { |l| l.start_with?("- [ ] xpirience-infra/<repo>#") }
end

# Decisions are Tasks with the decision label, so the board can filter them.
decision = File.join(DIR, "decision.yml")
if File.exist?(decision)
  d = YAML.safe_load(File.read(decision))
  fail.("decision.yml", "labels must be [\"decision\"]") unless d["labels"] == ["decision"]
end

# Environment is free text: kanzen has several production instances.
bug = File.join(DIR, "bug.yml")
if File.exist?(bug)
  env = YAML.safe_load(File.read(bug))["body"].find { |b| b["id"] == "environment" }
  fail.("bug.yml", "environment must be an input, not a dropdown") unless env && env["type"] == "input"
end

if guide
  fail.("docs/issues.md", "must say to leave out empty optional sections") if guide.include?("never drop a heading")
  fail.("docs/issues.md", "must say how to use the decision label") unless guide.include?("`decision`")
  fail.("docs/issues.md", "must forbid local paths") unless guide.include?("local path")
  fail.("docs/issues.md", "must say one issue, one type") unless guide.include?("One issue, one type")
end

if fails.empty?
  puts "OK"
else
  puts fails
  exit 1
end
RUBY
