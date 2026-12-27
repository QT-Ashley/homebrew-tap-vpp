# SPDX-License-Identifier: Apache-2.0
# Copyright 2025-2026 Quashawn Ashley

require "digest"

class VulnparsePin < Formula
  desc "Vulnerability Intelligence and Decision Support Engine"
  homepage "https://vulnparse-pin.com"
  url "https://github.com/NullEgress/VulnParse-Pin/releases/download/v2.2.1/vulnparse_pin-2.2.1.tar.gz"
  sha256 "651952e7dee320405fc84a48bea84ff244af3ec0705594d0a0c9b0a0eaa01024"
  license "Apache-2.0"

  bottle do
    root_url "https://github.com/NullEgress/VulnParse-Pin/releases/download/v2.2.1"
    sha256 cellar: :any_skip_relocation, arm64_sequoia: "edede6c29abc23dfc79ec8d72ac06a7cb2f70d6403655dad07b543c0bdecfeb1"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "b60df3541caa64764f255e526c47ed9d3280ca785696b825102564b9105cb5f1"
    sha256 cellar: :any_skip_relocation, arm64_linux: "fbe02fc456eabae84d6f1206766f22ab7084e2dbec305d322bfa16e606de40ff"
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
