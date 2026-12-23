class Potoo < Formula
  desc "Calm Mac app for reviewing GitHub pull requests"
  homepage "https://github.com/aniket-hue/potoo"
  url "https://github.com/aniket-hue/potoo.git", tag: "v0.1.0"
  license all_of: ["MIT", "CC-BY-4.0", "OFL-1.1"]
  head "https://github.com/aniket-hue/potoo.git", branch: "main"

  depends_on macos: :sonoma

  def install
    system "sh", "build.sh"
    prefix.install "Potoo.app"
    (bin/"potoo").write <<~SH
      #!/bin/sh
      exec open "#{opt_prefix}/Potoo.app"
    SH
  end

  def caveats
    <<~EOS
      Start Potoo with: potoo
      To see it in Launchpad and Spotlight, link it once:
        ln -s #{opt_prefix}/Potoo.app /Applications/Potoo.app
    EOS
  end

  test do
    assert_path_exists prefix/"Potoo.app/Contents/MacOS/Review"
  end
end
