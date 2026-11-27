class Sargent < Formula
  desc "Sparse ARG-based ENcoding of Traits: genomic prediction using ARGs"
  homepage "https://github.com/CshlSiepelLab/sargent"
  url "https://github.com/CshlSiepelLab/sargent/archive/refs/tags/v0.10.0.tar.gz"
  sha256 "c0f50b0e68aab0a7101c5f31f3523e4dcda25f226c35c1b467a22e86eb36242a"
  license "BSD-3-Clause"

  depends_on "cmake" => :build

  on_macos do
    depends_on "libomp"
  end

  on_linux do
    depends_on "openblas"
  end

  # The tskit C library, fetched from tskit-dev and compiled into sargent.
  # Keep in sync with the third_party/tskit submodule in the sargent repo.
  resource "tskit" do
    url "https://github.com/tskit-dev/tskit/archive/refs/tags/C_1.3.1.tar.gz"
    sha256 "87e1cd9591cc9cf22f2fedf6e846c495f4573ac09f1b7d5ac12f7d569ee71d58"
  end

  def install
    resource("tskit").stage buildpath/"tskit"

    args = ["-DTSKIT_SOURCE_DIR=#{buildpath}/tskit/c"]
    if OS.mac?
      libomp = Formula["libomp"]
      args += [
        "-DOpenMP_C_FLAGS=-Xpreprocessor -fopenmp -I#{libomp.opt_include}",
        "-DOpenMP_C_LIB_NAMES=omp",
        "-DOpenMP_omp_LIBRARY=#{libomp.opt_lib}/libomp.dylib",
      ]
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    pkgshare.install "examples"
    (prefix/"licenses").install buildpath/"tskit/LICENSE" => "tskit-LICENSE"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/sargent --version")

    cp_r pkgshare/"examples", testpath
    system bin/"sargent", "--silent", "--stage1-gibbs", "--joint", "--uniform-arg",
           "--gibbs-iter", "200", "--gibbs-burn", "50", "-o", "toy",
           "examples/toy.phen", "examples/toy.trees", "examples/toy"
    assert_match "\"mode\":            \"joint\"", (testpath/"toy.summary.json").read
  end
end
