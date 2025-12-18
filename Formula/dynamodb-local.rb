class DynamodbLocal < Formula
  desc "Development tool for DynamoDB (local server)"
  homepage "https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/DynamoDBLocal.html"

  # Versioned approach from the Homebrew cask
  version "2025-09-11"
  url "https://d1ni2b6xgvw0s0.cloudfront.net/v2.x/dynamodb_local_#{version}.tar.gz",
      verified: "d1ni2b6xgvw0s0.cloudfront.net/"
  sha256 "3197d1a68abcb666737bf6b1feb6d5a9507ffc195979d7ef6048473890bfe542"

  depends_on "openjdk"

  def data_path
    var/"lib/dynamodb-local"
  end

  def install
    # Tarball contents (same files the old formula/cask wrappers expect)
    libexec.install "DynamoDBLocal.jar"
    libexec.install "DynamoDBLocal_lib"

    # Optional docs if present
    %w[LICENSE.txt README.txt THIRD-PARTY-LICENSES.txt].each do |f|
      prefix.install f if File.exist?(f)
    end

    (bin/"dynamodb-local").write <<~EOS
      #!/bin/sh
      set -e

      DATA_DIR="${DYNAMODB_LOCAL_DATA_DIR:-#{data_path}}"
      PORT="${DYNAMODB_LOCAL_PORT:-8000}"

      mkdir -p "$DATA_DIR"

      exec "#{Formula["openjdk"].opt_bin}/java" \\
        -Djava.library.path="#{libexec}/DynamoDBLocal_lib" \\
        -jar "#{libexec}/DynamoDBLocal.jar" \\
        -sharedDb \\
        -delayTransientStatuses \\
        -dbPath "$DATA_DIR" \\
        -port "$PORT" \\
        "$@"
    EOS
    chmod 0755, bin/"dynamodb-local"
  end

  def post_install
    data_path.mkpath
    (var/"log").mkpath
  end

  # Modern brew services support (replacement for old `plist`)
  service do
    run [opt_bin/"dynamodb-local"]
    keep_alive true
    working_dir var/"lib/dynamodb-local"
    log_path var/"log/dynamodb-local.log"
    error_log_path var/"log/dynamodb-local.err.log"
  end

  # Livecheck adapted from the cask (avoid `blank?` which is cask-specific)
  livecheck do
    url "https://d1ni2b6xgvw0s0.cloudfront.net/"
    regex(/dynamodb[._-]local[._-]v?(\\d+(?:[.-]\\d+)+)\\.t/i)
    strategy :xml do |xml, regex|
      xml.get_elements("//Contents/Key").filter_map do |item|
        match = item.text&.strip&.match(regex)
        match && match[1]
      end
    end
  end

  test do
    system bin/"dynamodb-local", "-help"
  end
end
