# SPDX-License-Identifier: Apache-2.0
# Copyright 2025-2026 Quashawn Ashley

class VulnparsePin < Formula
  desc "Vulnerability Intelligence and Decision Support Engine"
  homepage "https://vulnparse-pin.com"
  url "https://github.com/QT-Ashley/VulnParse-Pin/releases/download/v2.1.1/vulnparse_pin-2.1.1.tar.gz"
  sha256 "cbe2b860277174f79c68b253a93316d161a2237baa6e40dfb00df83934baca81"
  license "Apache-2.0"

  bottle do
    root_url "https://github.com/QT-Ashley/VulnParse-Pin/releases/download/v2.1.1"
    sha256 cellar: :any_skip_relocation, arm64_sequoia: "e61a05501c02f35070dddf6410da95c99d4908a5b0cffc1f6324a7d22eee46df"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "3a3ef38ca3049375d8802a2716edbf615bdbb31bcb0e7aa92a45b72f249976c6"
    sha256 cellar: :any_skip_relocation, arm64_linux: "8848c4220c9c1d1f58f3387b82831445b237a651642aaae69574186a1a43ad6b"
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
