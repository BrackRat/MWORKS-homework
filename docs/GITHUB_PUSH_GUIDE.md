# 将曾科然模块推送到小组 GitHub 仓库

目标仓库：https://github.com/BrackRat/MWORKS-homework
克隆地址：https://github.com/BrackRat/MWORKS-homework.git
截图中的默认分支：master。

## 1. 找到链接

仓库首页点击绿色 Code，选择 Local / HTTPS，复制地址右侧按钮。也可直接使用上面的克隆地址。浏览器里的仓库首页网址和末尾带 .git 的克隆地址都指向同一仓库。

## 2. 首次准备：克隆已有仓库

在 Windows 打开 PowerShell，逐段执行下面命令。E:\MWORKS-GitHub 是新的本地克隆位置；如果已存在同名文件夹，请改一个未使用的名称。

```powershell
git clone https://github.com/BrackRat/MWORKS-homework.git E:\MWORKS-GitHub
Set-Location E:\MWORKS-GitHub
git branch --show-current
git remote -v
```

正常应看到分支 master 和 origin 指向 BrackRat/MWORKS-homework。若提示登录，使用能访问该私有仓库的 GitHub 账号，在 Git Credential Manager 打开的窗口完成登录。能浏览仓库并不一定有写权限；推送需要仓库写权限。

如果提示找不到 git，本机 Git 在 E:\Git\cmd\git.exe，可先在本次 PowerShell 窗口执行：

```powershell
$env:Path = 'E:\Git\cmd;' + $env:Path
```

原解压目录位于 E:\dataintelligence\MWORKS-homework-master\MWORKS-homework-master。它的上级 E:\dataintelligence 有一个无提交、无远程的 Git 仓库，还暂存了选题报告。这里使用新的克隆目录，接续小组已有提交记录。不要在那个上级目录直接 git add .。

## 3. 复制整理好的代码

已经准备好以下代码文件夹，里面保留运行所需 MAT 输入，未放入 Word 报告、运行日志、测试临时 MAT 或压缩包：

E:\dataintelligence\MWORKS_GitHub_upload

在同一个 PowerShell 窗口执行：

```powershell
$source = 'E:\dataintelligence\MWORKS_GitHub_upload'
$destination = 'E:\MWORKS-GitHub'
Get-ChildItem -LiteralPath $source -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $destination -Recurse -Force
}
Set-Location $destination
git status --short
git diff --stat
git diff -- code data
```

先检查差异：原有 code/config.m、signal_generation.m、fft_analysis.m 和两份输入 MAT 本次没有修改。如果它们显示差异，可能是小组远端已有更新，请先停止提交并保留差异，不要覆盖组员的新版本。

复制的是代码文件夹内部内容，不要把整个 MWORKS-homework-master 文件夹套在仓库里面。最终仓库根目录应直接出现 code、julia、data、README.md 和 run_mworks.ps1。

## 4. 可选：本机重新运行

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_mworks.ps1
Get-Content .\report\run_status.txt -TotalCount 1
```

首行 PASS 表示本次完整入口成功。运行只会产生本地实验输出，.gitignore 已将它们排除。M 语言兼容入口尚未实际验收，推荐 Julia 入口。

## 5. 提交并推送

下面选择提交范围；先查看暂存清单，再提交。清单应以源码、两个共享 MAT、README、说明和原有图像为主，不应有 Word、zip 或本机许可证文件。

```powershell
git add -- .gitignore .gitattributes README.md run_mworks.ps1 run_mworks_mlang.ps1 code julia data/signal_data.mat data/fft_results.mat figures/signal figures/spectrum docs tests/test_scripts.jl
git diff --cached --stat
git diff --cached --name-only
```

确认后执行：

```powershell
git commit -m "Complete Zeng Keran MWORKS filtering and evaluation"
git push origin master
```

如果 Git 首次要求配置提交身份，使用你自己的姓名和邮箱，仅对本仓库设置：

```powershell
git config user.name "你的 GitHub 用户名或姓名"
git config user.email "你的 GitHub 提交邮箱"
```

然后重新执行 git commit 和 git push。推送成功后刷新 GitHub 页面，最新提交中应出现 julia/code、滤波与评价脚本及更新后的 README。

## 常见情况

- Repository not found：确认地址、登录账号及私有仓库访问权限。
- 403 / permission denied：请仓库所有者将当前账号添加为 collaborator，并接受邀请；登录需使用该账号。
- master 受保护：本地提交后运行 `git switch -c zengkeran-filter` 和 `git push -u origin zengkeran-filter`，再在 GitHub 点击 Compare & pull request，将该分支合并到 master。
- rejected / fetch first：其他成员已经推送新提交。先停止，保留当前代码，把完整报错发来处理；不要强制推送。
- nothing to commit：文件与当前提交相同。先确认复制位置，再查看 git status。

Word 中期报告已在原工程 report 文件夹，包含学号、手机号等成员信息，按课程要求单独提交。本指南没有推送到 GitHub；所有 commit / push 由你按上述步骤执行。