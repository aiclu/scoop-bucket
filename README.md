# my-bucket

Xiangyu 的个人 Scoop bucket。

## 目录结构

```
my-bucket/
├── bucket/          # 应用 manifest（<app>.json），Scoop 会自动识别此子目录
│   └── <app>.json
└── README.md
```

> 也支持把 `<app>.json` 直接放在仓库根目录；使用 `bucket/` 子目录与 ScoopInstaller/Main 官方布局一致，便于仓库根目录放文档、脚本和测试。

## 本地使用

本 bucket 已位于 `$SCOOP\buckets\my-bucket`，无需额外 `scoop bucket add` 即可被识别：

```powershell
scoop bucket list
scoop search <app>
scoop info my-bucket/<app>
scoop install my-bucket/<app>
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
scoop info my-bucket/hello
```

3. 提交：

```bash
git add bucket/hello.json
git commit -m "hello: Add version 1.0.0"
```

## 发布到 GitHub（分享给他人）

1. 在 GitHub 新建空仓库 `my-bucket`（不要勾选 README/LICENSE 初始化）。
2. 关联远程并推送：

```bash
git remote add origin https://github.com/<your-name>/my-bucket.git
git push -u origin main
```

3. 其他人即可添加：

```powershell
scoop bucket add my-bucket https://github.com/<your-name>/my-bucket.git
```

## 改名

若想把 `my-bucket` 换成其他名字：

```powershell
scoop bucket rm my-bucket
Rename-Item "$env:SCOOP\buckets\my-bucket" "<new-name>"
```
