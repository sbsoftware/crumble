require "./spec_helper"
require "file/tempfile"

describe "watch.sh" do
  it "has valid shell syntax" do
    Process.run("sh", ["-n", Path[__DIR__, "..", "src", "watch.sh"].to_s]).success?.should be_true
    Process.run("sh", ["-n", Path[__DIR__, "..", "src", "cli", "templates", "watch.sh"].to_s]).success?.should be_true
  end

  it "loads shell configuration for container launches and reloads it on restart" do
    dir = File.tempname("crumble-watch", nil)
    Dir.mkdir(dir)
    begin
      File.write("#{dir}/crystal", "#!/bin/sh\nprintf '%s\\n' \"${GREETING-unset}\" \"$DATABASE_URL\" \"$ORMA_CONTINUOUS_MIGRATION\" \"$LOG_LEVEL\"\n")
      File.chmod("#{dir}/crystal", 0o755)
      script = Path[__DIR__, "..", "src", "watch.sh"].expand.to_s
      env = {"PATH" => "#{dir}:#{ENV["PATH"]}", "DATABASE_URL" => "host-db", "ORMA_CONTINUOUS_MIGRATION" => "", "LOG_LEVEL" => "host-log"}

      File.write("#{dir}/.env", "GREETING='hello world'\nDATABASE_URL=project-db\nLOG_LEVEL=\"$GREETING\"\n")
      output = IO::Memory.new
      Process.run("sh", [script, "--docker-run", "src/app.cr", "3000"], env: env, chdir: dir, output: output).success?.should be_true
      output.to_s.should eq("hello world\nproject-db\n1\nhello world\n")

      File.write("#{dir}/.env", "GREETING='changed value'\n")
      output = IO::Memory.new
      Process.run("sh", [script, "--docker-run", "src/app.cr", "3000"], env: env, chdir: dir, output: output).success?.should be_true
      output.to_s.should eq("changed value\nhost-db\n1\nhost-log\n")

      File.delete("#{dir}/.env")
      output = IO::Memory.new
      Process.run("sh", [script, "--docker-run", "src/app.cr", "3000"], env: env.merge({"DATABASE_URL" => "", "LOG_LEVEL" => ""}), chdir: dir, output: output).success?.should be_true
      output.to_s.should eq("unset\nsqlite3://./data.db\n1\ntrace\n")
    ensure
      FileUtils.rm_rf(dir)
    end
  end

  it "exports project configuration to local watcher processes" do
    dir = File.tempname("crumble-watch", nil)
    Dir.mkdir(dir)
    begin
      File.write("#{dir}/watchexec", "#!/bin/sh\nprintf '%s\\n' \"$GREETING\" \"$DATABASE_URL\"\n")
      File.chmod("#{dir}/watchexec", 0o755)
      File.write("#{dir}/.env", "GREETING='hello world'\nDATABASE_URL=project-db\n")
      output = IO::Memory.new
      script = Path[__DIR__, "..", "src", "watch.sh"].expand.to_s
      Process.run("sh", [script, "app", "3000"], env: {"PATH" => "#{dir}:#{ENV["PATH"]}", "DATABASE_URL" => "host-db"}, chdir: dir, output: output).success?.should be_true
      output.to_s.scan("hello world\nproject-db\n").size.should eq(2)
    ensure
      FileUtils.rm_rf(dir)
    end
  end
end
