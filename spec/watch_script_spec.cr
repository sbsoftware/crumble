require "file_utils"
require "./spec_helper"

describe "watch.sh" do
  it "has valid shell syntax" do
    Process.run("sh", ["-n", Path[__DIR__, "..", "src", "watch.sh"].to_s]).success?.should be_true
    Process.run("sh", ["-n", Path[__DIR__, "..", "src", "cli", "templates", "watch.sh"].to_s]).success?.should be_true
  end

  it "selects polling at startup based on the host and .env override" do
    directory = File.tempname("watch-script-spec")
    begin
      Dir.mkdir_p(Path[directory, "bin"])
      Dir.mkdir_p(Path[directory, "lib", "crumble", "src"])
      FileUtils.cp(Path[__DIR__, "..", "src", "cli", "templates", "watch.sh"], Path[directory, "watch.sh"])
      File.write(Path[directory, "bin", "uname"], "#!/bin/sh\nprintf '%s\\n' \"$TEST_UNAME\"\n")
      File.chmod(Path[directory, "bin", "uname"], 0o755)
      File.write(Path[directory, "lib", "crumble", "src", "watch.sh"], "#!/bin/sh\nprintf '%s\\n' \"$*\"\n")
      File.chmod(Path[directory, "lib", "crumble", "src", "watch.sh"], 0o755)

      { {"Linux", "", false}, {"Darwin", "", true}, {"MINGW64_NT", "", true}, {"Linux", "1", true}, {"Darwin", "0", false} }.each do |platform, override, poll|
        File.write(Path[directory, ".env"], "CRUMBLE_WATCH_POLL=#{override}\n")
        output = IO::Memory.new
        Process.run("/bin/sh", [Path[directory, "watch.sh"].to_s], env: {"PATH" => "#{directory}/bin:#{ENV["PATH"]}", "TEST_UNAME" => platform}, output: output).success?.should be_true
        output.to_s.includes?("--poll").should eq(poll)
      end
    ensure
      FileUtils.rm_rf(directory)
    end
  end

  it "passes polling to watchexec only when requested in the container" do
    directory = File.tempname("watch-script-spec")
    begin
      Dir.mkdir_p(directory)
      File.write(Path[directory, "watchexec"], "#!/bin/sh\nprintf '%s\\n' \"$*\"\n")
      File.chmod(Path[directory, "watchexec"], 0o755)
      [false, true].each do |poll|
        output = IO::Memory.new
        args = [Path[__DIR__, "..", "src", "watch.sh"].to_s, "--docker-container", "src/example.cr", "3000"]
        args << "--poll" if poll
        Process.run("/bin/sh", args, env: {"PATH" => directory}, output: output).success?.should be_true
        output.to_s.includes?("--poll 1000").should eq(poll)
        output.to_s.should contain("-w src -w lib -e cr")
        output.to_s.should contain("--docker-run src/example.cr 3000")
      end
    ensure
      FileUtils.rm_rf(directory)
    end
  end

  it "forwards the polling choice to the Docker container" do
    directory = File.tempname("watch-script-spec")
    begin
      Dir.mkdir_p(directory)
      File.write(Path[directory, "Dockerfile"], "")
      File.write(Path[directory, "docker"], "#!/bin/sh\nexit 0\n")
      File.chmod(Path[directory, "docker"], 0o755)
      File.write(Path[directory, "watchexec"], "#!/bin/sh\nfor arg do :; done\nprintf '%s\\n' \"$arg\"\n")
      File.chmod(Path[directory, "watchexec"], 0o755)
      [false, true].each do |poll|
        output = IO::Memory.new
        args = [Path[__DIR__, "..", "src", "watch.sh"].to_s, "example", "3000"]
        args << "--poll" if poll
        Process.run("/bin/sh", args, chdir: directory, env: {"PATH" => "#{directory}:#{ENV["PATH"]}"}, output: output).success?.should be_true
        output.to_s.should contain("--docker-container 'src/example.cr' '3000'")
        output.to_s.includes?("--poll").should eq(poll)
      end
    ensure
      FileUtils.rm_rf(directory)
    end
  end
end
