<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Masuk — KuyGo Admin</title>
    <link rel="stylesheet" href="{{ asset('css/admin.css') }}">
</head>
<body>
<div class="login-page">
    <div class="login-card">
        <div class="logo">Kuy<span>Go</span></div>
        <p class="sub">Masuk ke Admin Dashboard untuk mengelola pengguna, driver, dan pesanan.</p>

        @if ($errors->any())
            <div class="alert error">{{ $errors->first() }}</div>
        @endif

        <form method="POST" action="{{ route('admin.login.submit') }}">
            @csrf
            <label for="email">Email Admin</label>
            <input id="email" type="email" name="email" value="{{ old('email') }}" required autofocus placeholder="admin@kuygo.id">

            <label for="password">Password</label>
            <input id="password" type="password" name="password" required placeholder="••••••••">

            <label class="remember">
                <input type="checkbox" name="remember" value="1"> Ingat saya
            </label>

            <button type="submit" class="btn primary">Masuk</button>
        </form>
    </div>
</div>
</body>
</html>
