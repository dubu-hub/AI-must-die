# 上传到 GitHub

1. 在 GitHub 创建一个空仓库，例如 `AI必须死`。创建时不要勾选自动生成 README、`.gitignore` 或许可证，因为本目录已经包含项目文件。
2. 在 PowerShell 中进入本目录并运行以下命令，将地址替换为新仓库的 HTTPS 地址。

```powershell
git add .
git commit -m "Initial commit"
git remote add origin https://github.com/用户名/仓库名.git
git push -u origin main
```

本目录已初始化为 Git 仓库，默认分支为 `main`。首次提交前如需设置 Git 作者信息，可运行 `git config user.name "你的名字"` 和 `git config user.email "你的邮箱"`。

使用 Godot 4.7.2 标准版打开根目录中的 `project.godot`。首次打开时等待素材导入完成，再按 F5 运行。