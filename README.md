# aiclu

Xiangyu 的个人 Scoop bucket。

## 目录结构

```
aiclu/
├── bucket/          # 应用 manifest（<app>.json），Scoop 会自动识别此子目录
│   └── <app>.json
└── README.md
```

> 也支持把 `<app>.json` 直接放在仓库根目录；使用 `bucket/` 子目录与 ScoopInstaller/Main 官方布局一致，便于仓库根目录放文档、脚本和测试。

## 本地使用

本 bucket 已位于 `$SCOOP\buckets\aiclu`，无需额外 `scoop bucket add` 即可被识别：

```powershell
scoop bucket list
scoop search <app>
scoop info aiclu/<app>
scoop install aiclu/<app>
```

## 添加新应用

1. 在 `bucket/` 下新建 `<app>.json`，例如 `bucket/hello.json`：

```json
{
    "version": "1.0.0",
    "description": "My first Scoop app",
    "homepage": "https://example.com",
    "url": "https://example.com/hello-1.0.0.zip",
    "hash": "sha256:...",
    "bin": "hello.exe",
    "checkver": "github",
    "autoupdate": {
        "url": "https://example.com/hello-$version.zip"
    }
}
```

2. 校验 JSON 与 Scoop 解析：

```powershell
scoop info aiclu/hello
```

3. 提交：

```bash
git add bucket/hello.json
git commit -m "hello: Add version 1.0.0"
```

## 发布到 GitHub（分享给他人）

1. 在 GitHub 新建空仓库 `scoop-bucket`（不要勾选 README/LICENSE 初始化）；仓库名可与 bucket 名不同。
2. 关联远程并推送：

```bash
git remote add origin https://github.com/aiclu/scoop-bucket.git
git push -u origin main
```

3. 其他人即可添加（本地 bucket 名可自定义，这里用 `aiclu`）：

```powershell
scoop bucket add aiclu https://github.com/aiclu/scoop-bucket.git
```

## 改名

Scoop 按 `$env:SCOOP\buckets` 下的目录名识别 bucket，直接重命名目录即可（**不要**先执行 `scoop bucket rm`，它会删除整个目录）：

```powershell
Rename-Item "$env:SCOOP\buckets\aiclu" "<new-name>"
```
