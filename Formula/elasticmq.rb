class Elasticmq < Formula
  desc "In-memory message queue with an Amazon SQS-compatible interface"
  homepage "https://github.com/softwaremill/elasticmq"
  version "1.6.15"
  url "https://s3-eu-west-1.amazonaws.com/softwaremill-public/elasticmq-server-#{version}.jar"
  sha256 "6a5c51645c7e5259382989e521538295a8e4d8c99f9df528a24bb674c25dedce"
  license "Apache-2.0"

  depends_on "openjdk"

  def install
    jar = File.basename(stable.url)
    libexec.install jar => "elasticmq-server.jar"

    (etc/"elasticmq").mkpath
    conf = etc/"elasticmq/elasticmq.conf"
    unless conf.exist?
      conf.write <<~EOS
        include classpath("application.conf")

        node-address {
          protocol = http
          host = localhost
          port = 9324
          context-path = ""
        }

        rest-sqs {
          enabled = true
          bind-port = 9324
          bind-hostname = "0.0.0.0"
          sqs-limits = strict
        }

        ui {
          enabled = true
          bind-port = 9325
          bind-hostname = "0.0.0.0"
        }
      EOS
    end

    (bin/"elasticmq").write <<~EOS
      #!/bin/bash
      exec "#{Formula["openjdk"].opt_bin}/java" \\
        -Dconfig.file="#{etc}/elasticmq/elasticmq.conf" \\
        -jar "#{libexec}/elasticmq-server.jar"
    EOS
    chmod 0755, bin/"elasticmq"
  end

  service do
    run [Formula["openjdk"].opt_bin/"java",
         "-Dconfig.file=#{etc}/elasticmq/elasticmq.conf",
         "-jar", opt_libexec/"elasticmq-server.jar"]
    keep_alive true
    log_path var/"log/elasticmq.log"
    error_log_path var/"log/elasticmq.err.log"
  end

  test do
    assert_predicate libexec/"elasticmq-server.jar", :exist?
    assert_predicate bin/"elasticmq", :exist?
  end
end
