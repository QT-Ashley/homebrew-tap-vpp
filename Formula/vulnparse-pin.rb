# SPDX-License-Identifier: Apache-2.0
# Copyright 2025-2026 Quashawn Ashley

require "digest"

class VulnparsePin < Formula
  desc "Vulnerability Intelligence and Decision Support Engine"
  homepage "https://vulnparse-pin.com"
  url "https://github.com/NullEgress/VulnParse-Pin/releases/download/v2.3.0/vulnparse_pin-2.3.0.tar.gz"
  sha256 "dff83f1083f9326d6585a5dc17aa2bcb3c32f0218b8c3e698ed8f0b4899e2521"
  license "Apache-2.0"

  bottle do
    root_url "https://github.com/NullEgress/VulnParse-Pin/releases/download/v2.3.0"
    sha256 cellar: :any_skip_relocation, arm64_sequoia: "ca642bd80204677ab4d49bec3ce555c1c4d61fd7c307fbf14ac00583745aeae5"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "68bec747ab17e4278577a0263c9cc38badacc7f5fa114dcff52fbb6a304d65ca"
    sha256 cellar: :any_skip_relocation, arm64_linux: "f17893d243605673b1d267e09f8ebd4d4244cc56d5b1c0a5d2f4f98baff69afc"
  end

  depends_on "python@3.12"

  def install
    python3 = Formula["python@3.12"].opt_bin/"python3.12"
    build_venv = buildpath/"build-venv"
    system python3, "-m", "venv", build_venv
    system build_venv/"bin/python", "-m", "pip", "install",
           "--no-cache-dir", "--require-hashes", "--only-binary=:all:",
           "-r", buildpath/"packaging/requirements-build.txt"
    system build_venv/"bin/python", "-m", "build", "--no-isolation",
           "--wheel", "--outdir", buildpath/"dist-wheel", buildpath

    system python3, "-m", "venv", libexec
    system libexec/"bin/python", "-m", "pip", "install",
           "--no-cache-dir", "--require-hashes", "--only-binary=:all:",
           "-r", buildpath/"packaging/requirements-ui.txt"

    wheel = Dir[buildpath/"dist-wheel/*.whl"].fetch(0)
    wheel_sha = Digest::SHA256.file(wheel).hexdigest
    wheel_req = buildpath/"vpp-wheel.txt"
    wheel_req.write("#{wheel} --hash=sha256:#{wheel_sha}\n")
    system libexec/"bin/python", "-m", "pip", "install",
           "--no-cache-dir", "--no-index", "--no-deps", "--require-hashes",
           "-r", wheel_req

    %w[vpp vulnparse-pin].each do |cmd|
      (bin/cmd).write <<~SH
        #!/bin/sh
        set -eu
        exec "#{libexec}/bin/python" -I "#{libexec}/bin/#{cmd}" "$@"
      SH
      chmod 0755, bin/cmd
    end

    if (buildpath/"packaging/generate_cli_assets.py").exist?
      assets_dir = buildpath/"build-cli-assets"
      system python3, buildpath/"packaging/generate_cli_assets.py", "--out-dir", assets_dir, "--version", version.to_s
      man1.install assets_dir/"vpp.1", assets_dir/"vulnparse-pin.1"
      cp assets_dir/"vpp.bash", assets_dir/"vulnparse-pin.bash"
      bash_completion.install assets_dir/"vpp.bash" => "vpp"
      bash_completion.install assets_dir/"vulnparse-pin.bash" => "vulnparse-pin"
      zsh_completion.install assets_dir/"_vpp"
      fish_completion.install assets_dir/"vpp.fish"
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/vpp --version")
    system bin/"vpp", "demo", "--no-ui", "--output-dir", testpath/"demo_out", "--db", testpath/"demo.db"
    system bin/"vpp", "verify", testpath/"demo_out/runmanifest.json"
  end
end
