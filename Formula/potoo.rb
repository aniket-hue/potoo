class Potoo < Formula
  desc "Calm Mac app for reviewing GitHub pull requests"
  homepage "https://github.com/aniket-hue/potoo"
  url "https://github.com/aniket-hue/potoo/releases/download/v0.1.0/Potoo.zip"
  sha256 "0a325b8ae4b7c16c94846ccfab869ed5d3ce2ad2cb1d6eb6f478e817081812ce"
  license all_of: ["MIT", "CC-BY-4.0", "OFL-1.1"]

  depends_on macos: :sonoma

  def install
    # Homebrew unpacks the zip and steps inside Potoo.app.
    (prefix/"Potoo.app").install "Contents"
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
