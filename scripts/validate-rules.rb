#!/usr/bin/env ruby
# frozen_string_literal: true

require "digest"
require "json"
require "open3"
require "optparse"
require "tmpdir"
require "yaml"

ROOT = File.expand_path("..", __dir__)
RULES_DATA_DIR = File.expand_path(ENV.fetch("RULES_DATA_DIR", File.join(ROOT, ".data")))
RULES_DATA_BASE = "https://raw.githubusercontent.com/7ac9d42/Rules-Data/main/"
MIHOMO_BIN = ENV.fetch("MIHOMO_BIN", "mihomo")
errors = []

def duplicate_mapping_keys(path)
  # Inspect the source AST: merged anchors stay aliases, so a valid explicit override is not a duplicate.
  document = Psych.parse_file(path)
  duplicates = []

  walk = lambda do |node, location|
    case node
    when Psych::Nodes::Mapping
      seen = {}
      node.children.each_slice(2) do |key_node, value_node|
        if key_node.is_a?(Psych::Nodes::Scalar)
          key = key_node.value
          key_location = key_node.start_line + 1
          if seen.key?(key)
            duplicates << "#{location}: duplicate mapping key #{key.inspect} " \
                          "at lines #{seen[key]} and #{key_location}"
          else
            seen[key] = key_location
          end
          child_location = "#{location}.#{key}"
        else
          child_location = "#{location}.<complex-key>"
        end
        walk.call(value_node, child_location)
      end
    when Psych::Nodes::Sequence
      node.children.each_with_index { |child, index| walk.call(child, "#{location}[#{index}]") }
    end
  end

  walk.call(document.root, "$")
  duplicates
end

# 配置语义与实际加载校验；规则产物校验已迁出到 Rules-Data。
def rules_data_file(path)
  root = "#{RULES_DATA_DIR}/"
  full = File.expand_path(path, RULES_DATA_DIR)
  raise "invalid provider path #{path.inspect}" unless path.start_with?("mihomo/") && full.start_with?(root)

  full
end

def validate_providers(config_path, config, manifest, digest_cache)
  providers = config["rule-providers"]
  return [["#{config_path}: missing rule-providers"], {}] unless providers.is_a?(Hash)

  local_paths = {}
  problems = providers.flat_map do |name, provider|
    label = "#{config_path}: rule-provider #{name}"
    next ["#{label}: must be a mapping"] unless provider.is_a?(Hash)

    problems = []
    problems << "#{label}: must be an http provider using Rules-Data" unless provider["type"] == "http"
    problems << "#{label}: inline payload is not allowed" if provider.key?("payload")
    url = provider["url"]
    unless url.is_a?(String) && url.start_with?(RULES_DATA_BASE)
      problems << "#{label}: url must start with #{RULES_DATA_BASE}: #{url.inspect}"
      next problems
    end

    relative = url.delete_prefix(RULES_DATA_BASE)
    entry = manifest[relative]
    unless entry.is_a?(Hash)
      problems << "#{label}: missing manifest entry for #{relative}"
      next problems
    end

    %w[behavior format].each do |field|
      expected = entry[field]
      unless expected.is_a?(String) && provider[field] == expected
        problems << "#{label}: #{field} #{provider[field].inspect} != manifest #{expected.inspect}"
      end
    end

    sha = entry["sha256"]
    unless sha.is_a?(String) && sha.match?(/\A[0-9a-f]{64}\z/)
      problems << "#{label}: invalid manifest sha256 for #{relative}"
      next problems
    end

    begin
      file = rules_data_file(relative)
      digest = digest_cache.fetch(file) do
        digest_cache[file] = File.file?(file) ? Digest::SHA256.file(file).hexdigest : nil
      end
      if digest.nil?
        problems << "#{label}: missing Rules-Data file #{relative}"
      elsif digest != sha
        problems << "#{label}: sha256 mismatch for #{relative}: #{digest} != #{sha}"
      end
      local_paths[name] = relative if problems.empty?
    rescue StandardError => e
      problems << "#{label}: #{e.message}"
    end
    problems
  end
  [problems, local_paths]
end

config_paths = []
OptionParser.new do |options|
  options.banner = "Usage: ruby scripts/validate-rules.rb [--config FILE ...]"
  options.on("--config FILE", "Only validate this configuration; repeat for multiple files") { |file| config_paths << file }
end.parse!
abort "Unexpected arguments: #{ARGV.join(' ')}" unless ARGV.empty?
config_paths = Dir.glob(File.join(ROOT, "configfull*.yaml")).sort if config_paths.empty?
abort "No configuration files found" if config_paths.empty?

manifest_path = File.join(RULES_DATA_DIR, "metadata", "manifest.json")
begin
  manifest_document = JSON.parse(File.read(manifest_path))
  manifest = manifest_document.fetch("files")
  raise "files must be an object" unless manifest.is_a?(Hash)
rescue StandardError => e
  warn "ERROR: #{manifest_path}: #{e.message}"
  exit 1
end

digest_cache = {}
config_paths.each do |config_path|
  begin
    duplicate_mapping_keys(config_path).each { |error| errors << "#{config_path}: #{error}" }
    config = YAML.safe_load_file(config_path, aliases: false)
    provider_errors, local_paths = validate_providers(config_path, config, manifest, digest_cache)
    errors.concat(provider_errors)
    next unless provider_errors.empty?

    Dir.mktmpdir("mihomo-config-validation-") do |directory|
      config.fetch("rule-providers").each do |name, provider|
        provider.replace(
          "type" => "file",
          "behavior" => provider.fetch("behavior"),
          "format" => provider.fetch("format"),
          "path" => rules_data_file(local_paths.fetch(name))
        )
      end
      local_config = File.join(directory, "config.yaml")
      File.write(local_config, JSON.generate(config))
      # 系统 timeout 同时终止内核，避免仅中止 Ruby 等待而遗留子进程。
      stdout, stderr, status = Open3.capture3({"SAFE_PATHS" => RULES_DATA_DIR}, "timeout", "--kill-after=5s", "30s",
                                            MIHOMO_BIN, "-t", "-d", directory, "-f", local_config)
      errors << "#{config_path}: mihomo test failed: #{stderr.strip}\n#{stdout.strip}" unless status.success?
    end
  rescue StandardError => e
    errors << "#{config_path}: #{e.message}"
  end
end
abort errors.join("\n") unless errors.empty?
puts "Validated #{config_paths.length} configurations."
