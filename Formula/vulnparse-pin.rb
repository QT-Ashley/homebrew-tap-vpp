# SPDX-License-Identifier: Apache-2.0
# Copyright 2025-2026 Quashawn Ashley

class VulnparsePin < Formula
  desc "Vulnerability Intelligence and Decision Support Engine"
  homepage "https://vulnparse-pin.com"
  url "https://github.com/QT-Ashley/VulnParse-Pin/releases/download/v2.1.0/vulnparse_pin-2.1.0.tar.gz"
  sha256 "c88d24165973ed5249e750cfaa36f01fa1b6b9d3d2d64e4bd6211c5304a2646a"
  license "Apache-2.0"

  bottle do
    root_url "https://github.com/QT-Ashley/VulnParse-Pin/releases/download/v2.1.0"
    sha256 cellar: :any_skip_relocation, arm64_sequoia: "de5dbb48f7644c5875708107cb16388257b8bd66aa14a2467f887c68f3ae494e"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "dae8c458bdcdea802de98b8742ee666e27d0345cc69170392c665ea0fc12993f"
    sha256 cellar: :any_skip_relocation, arm64_linux: "ed33b27943118b714638190f11afe298e02486703a3d367cd37fcc1e0f0e9fed"
  end

  depends_on "python@3.12"

  def install
    python3 = Formula["python@3.12"].opt_bin/"python3.12"
    system python3, "-m", "venv", libexec
    system libexec/"bin/python", "-m", "pip", "install", "--no-cache-dir", ".[ui]"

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
