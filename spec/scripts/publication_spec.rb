require 'minitest/autorun'
require 'jekyll'
require 'rexml/document'
require 'tmpdir'
require 'open3'
require 'fileutils'

describe 'Episode publication' do
  it 'renders a subtitle containing XML delimiters as text' do
    feed = File.read(File.expand_path('../../feed.xml', __dir__)).split(/^---\s*$/, 3).last.strip
    post = { 'description' => 'A & B <C>', 'date' => Time.utc(2026), 'duration' => 1,
             'audio_file_path' => 'https://example.org/001.mp3' }
    xml = Liquid::Template.parse(feed).render!({ 'site' => { 'posts' => [post] } },
                                              filters: [Jekyll::Filters])
    assert_equal post['description'], REXML::Document.new(xml).elements['rss/channel/item/itunes:subtitle'].text
  end

  it 'preserves an edited post and skips upload when rerun' do
    Dir.mktmpdir do |dir|
      Dir.mkdir("#{dir}/scripts")
      Dir.mkdir("#{dir}/_posts")
      FileUtils.cp(File.expand_path('../../scripts/create_post.rb', __dir__), "#{dir}/scripts")
      File.write("#{dir}/mp3info.rb", <<~FAKE)
        class Mp3Info
          def self.open(_file)
            yield Struct.new(:tag, :tag2, :length).new({'title' => 'Test'}, {'TIT3' => 'Test'}, 1)
          end
        end
      FAKE
      File.write("#{dir}/sync.sh", "#!/bin/sh\ntouch uploaded\n", perm: 0755)
      File.write("#{dir}/001.mp3", 'ID3')
      args = [RbConfig.ruby, '-I.', 'scripts/create_post.rb', '001.mp3', '2026-01-01']
      _, err, status = Open3.capture3(*args, chdir: dir, stdin_data: "1\n")
      assert status.success?, err
      File.delete("#{dir}/uploaded")
      post = "#{dir}/_posts/2026-01-01-001.md"
      File.write(post, 'edited')
      _, _, status = Open3.capture3(*args, chdir: dir, stdin_data: "1\n")
      assert_equal 'edited', File.read(post)
      refute status.success?
      refute File.exist?("#{dir}/uploaded")
    end
  end

  it 'rechecks credits after the other transcription finishes' do
    Dir.mktmpdir do |dir|
      File.write("#{dir}/fake_http.rb", <<~'FAKE')
        require 'net/http'
        def (Net::HTTP).start(*)
          yield self
        end

        def (Net::HTTP).request(req)
          if req.is_a?(Net::HTTP::Get)
            used = File.exist?('spent') ? 1 : 0
            json = { character_limit: 30000, character_count: used }.to_json
          else
            sleep 0.5
            File.write('spent', '1')
            json = '{"words":[{"type":"word","text":"OK","start":0,"end":1}]}'
          end
          Net::HTTPOK.new('1.1', '200', 'OK').tap do |response|
            response.define_singleton_method(:body) { json }
          end
        end
      FAKE
      script = File.expand_path('../../scripts/eleven_transcribe.rb', __dir__)
      env = { 'HOME' => dir, 'ELEVENLABS_API_KEY' => 'test', 'RESERVE_CREDITS' => '30000' }
      File.write("#{dir}/input.mp3", 'ID3')
      runs = 2.times.map do |n|
        Thread.new { Open3.capture3(env, RbConfig.ruby, '-r./fake_http', script, 'input.mp3', "#{n}.txt", chdir: dir) }
      end.map(&:value)
      assert_equal 1, runs.count { |_, _, status| status.success? }, runs.map { _1[1] }.join
      assert_equal 1, runs.count { |_, err, _| err.include?('29999') }
    end
  end
end
