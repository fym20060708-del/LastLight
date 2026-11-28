# 中文配音来源

当前版本：assets/voice_v3 包含全部53条新关键配音，采用 Qwen3-TTS-12Hz-1.7B-CustomVoice 内置 Serena 女声，使用逐段语气指令，无声音克隆。用户已明确授权发送现有53条原创台词及语气指令；官方演示成功生成5条，其余48条使用同款官方模型在本机RTX显卡完成。游戏仅使用新配音，旧配音目录已从发布包排除。

来源：https://huggingface.co/spaces/Qwen/Qwen3-TTS

当前模型来源：https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice

当前语音制作脚本：tools/make_qwen_local.py。独立环境位于 .runtime/qwen-env，模型位于 .runtime/qwen-model，均不随游戏分发。data/voice_manifest.json 记录53条音频的哈希与时长；tools/check_new_voice.py 检查完整性、格式、非静音及与旧配音的差异。

旧版归档：hexgrad/Kokoro-82M-v1.1-zh 的 zf_001 合成音频保留在工程 assets/voice，供回溯使用，未打入当前发布包。

官方模型卡：https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh

模型标明 Apache-2.0；语音模型和 Python 依赖仅用于制作，不随游戏分发。游戏包只携带合成 WAV。

复现：项目内 Python 环境安装 kokoro、soundfile、misaki[zh]，执行 tools/make_voice.py。台词表 data/voice_lines.json。修改字幕后，应同步更新对应语音。
