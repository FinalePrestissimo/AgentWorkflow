import argparse
import itertools
import os
import socket
import sys
import time

import torch
from torch import nn
from torch.nn import functional as F


IMAGE_SIZE = 512
PATCH_SIZE = 4
WIDTH = 1024
HEADS = 32
DEPTH = 30
TIMESTEPS = 1000


def make_image(device):
    axis = torch.linspace(-1, 1, IMAGE_SIZE, device=device)
    y, x = torch.meshgrid(axis, axis, indexing="ij")
    rings = torch.cos(24 * (x.square() + y.square()))
    return torch.stack((x, y, rings)).unsqueeze(0)


def modulate(tokens, shift, scale):
    return tokens * (1 + scale) + shift


class DiTBlock(nn.Module):
    def __init__(self):
        super().__init__()
        self.norm1 = nn.LayerNorm(WIDTH, elementwise_affine=False)
        self.attn = nn.MultiheadAttention(WIDTH, HEADS, batch_first=True)
        self.norm2 = nn.LayerNorm(WIDTH, elementwise_affine=False)
        self.mlp = nn.Sequential(
            nn.Linear(WIDTH, 4 * WIDTH),
            nn.GELU(approximate="tanh"),
            nn.Linear(4 * WIDTH, WIDTH),
        )
        # adaLN-Zero 让两个残差分支从零门控开始训练。
        self.ada = nn.Linear(WIDTH, 6 * WIDTH)
        nn.init.zeros_(self.ada.weight)
        nn.init.zeros_(self.ada.bias)

    def forward(self, x, condition):
        shift1, scale1, gate1, shift2, scale2, gate2 = self.ada(condition).chunk(6, dim=-1)
        h = modulate(self.norm1(x), shift1, scale1)
        x = x + gate1 * self.attn(h, h, h, need_weights=False)[0]
        return x + gate2 * self.mlp(modulate(self.norm2(x), shift2, scale2))


class DiT(nn.Module):
    def __init__(self):
        super().__init__()
        self.patch = nn.Conv2d(3, WIDTH, PATCH_SIZE, stride=PATCH_SIZE)
        self.grid = IMAGE_SIZE // PATCH_SIZE
        self.position = nn.Parameter(torch.randn(1, self.grid**2, WIDTH) * 0.02)
        freq = 10000 ** (-torch.arange(WIDTH // 2) / (WIDTH // 2))
        self.register_buffer("freq", freq)
        self.time_embed = nn.Sequential(
            nn.Linear(WIDTH, WIDTH), nn.SiLU(), nn.Linear(WIDTH, WIDTH), nn.SiLU()
        )
        self.blocks = nn.ModuleList(DiTBlock() for _ in range(DEPTH))
        self.norm = nn.LayerNorm(WIDTH, elementwise_affine=False)
        self.ada = nn.Linear(WIDTH, 2 * WIDTH)
        self.out = nn.Linear(WIDTH, 3 * PATCH_SIZE**2)

    def forward(self, image, t):
        phase = t[:, None] * self.freq
        condition = self.time_embed(torch.cat((phase.cos(), phase.sin()), dim=-1))
        condition = condition.unsqueeze(1)
        x = self.patch(image).flatten(2).transpose(1, 2) + self.position
        for block in self.blocks:
            x = block(x, condition)
        shift, scale = self.ada(condition).chunk(2, dim=-1)
        patches = self.out(modulate(self.norm(x), shift, scale))
        pixels = patches.transpose(1, 2).reshape(image.size(0), -1, self.grid, self.grid)
        return F.pixel_shuffle(pixels, PATCH_SIZE)


def train(device, steps=None):
    if sys.platform == "darwin":
        raise RuntimeError("macOS 仅用于维护 Git 仓库，请在远端执行机上训练。")
    cuda = device.type == "cuda"
    print(
        f"host={socket.gethostname()} pid={os.getpid()} device={device} "
        f"gpu={torch.cuda.get_device_name(device) if cuda else '-'} "
        f"CUDA_VISIBLE_DEVICES={os.getenv('CUDA_VISIBLE_DEVICES', 'unset')} "
        "precision=fp32",
        flush=True,
    )
    with torch.device(device):
        model = DiT().train()
    optimizer = torch.optim.AdamW(model.parameters(), lr=1e-4)
    clean = make_image(device)
    betas = torch.linspace(1e-4, 0.02, TIMESTEPS, device=device)
    alpha_bar = (1 - betas).cumprod(0)
    count = sum(p.numel() for p in model.parameters())
    print(
        f"image={IMAGE_SIZE}x{IMAGE_SIZE} patch={PATCH_SIZE} depth={DEPTH} "
        f"width={WIDTH} heads={HEADS} parameters={count:,}",
        flush=True,
    )

    started = time.monotonic()
    last_step = 0
    for step in itertools.count(1):
        t = torch.randint(TIMESTEPS, (1,), device=device)
        alpha = alpha_bar[t].view(1, 1, 1, 1)
        noise = torch.randn_like(clean)
        noisy = alpha.sqrt() * clean + (1 - alpha).sqrt() * noise

        optimizer.zero_grad(set_to_none=True)
        loss = F.mse_loss(model(noisy, t), noise)
        loss.backward()
        nn.utils.clip_grad_norm_(model.parameters(), 1.0, error_if_nonfinite=True)
        optimizer.step()

        if step == 1 or step % 100 == 0 or step == steps:
            value = loss.item()
            now = time.monotonic()
            speed = (step - last_step) / (now - started)
            print(f"step={step} loss={value:.6f} steps/s={speed:.2f}", flush=True)
            started, last_step = now, step
        if step == steps:
            break


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--steps", type=int, help="只运行指定步数，默认持续训练")
    parser.add_argument("--device", choices=("cuda", "cpu"), default="cuda")
    args = parser.parse_args()
    if args.steps is not None and args.steps < 1:
        parser.error("--steps 必须为正整数")
    if args.device == "cuda" and not torch.cuda.is_available():
        parser.error("无法使用 CUDA，请检查 GPU 和 PyTorch 环境")
    try:
        train(torch.device(args.device), args.steps)
    except KeyboardInterrupt:
        print("训练已停止。", flush=True)


if __name__ == "__main__":
    main()
