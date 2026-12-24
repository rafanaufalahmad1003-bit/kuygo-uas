@extends('admin.layout')

@section('title', 'Pengguna')
@section('subtitle', 'Kelola data passenger KuyGo')

@section('content')
    <div class="panel">
        <form method="GET" class="filters">
            <input type="text" name="q" value="{{ request('q') }}" placeholder="Cari nama, email, atau nomor HP">
            <select name="status">
                <option value="">Semua status</option>
                <option value="active" @selected(request('status') === 'active')>Active</option>
                <option value="suspended" @selected(request('status') === 'suspended')>Suspended</option>
            </select>
            <button class="btn primary" type="submit">Cari</button>
            <a class="btn ghost" href="{{ route('admin.passengers.index') }}">Reset</a>
        </form>

        <table>
            <thead>
            <tr>
                <th>ID</th>
                <th>Nama</th>
                <th>Email / HP</th>
                <th>Login</th>
                <th>Pesanan</th>
                <th>Status</th>
                <th>Aksi</th>
            </tr>
            </thead>
            <tbody>
            @forelse ($passengers as $passenger)
                <tr>
                    <td>#{{ $passenger->id }}</td>
                    <td><strong>{{ $passenger->name }}</strong></td>
                    <td>
                        {{ $passenger->email }}
                        <br><small>{{ $passenger->phone ?: '-' }}</small>
                    </td>
                    <td><span class="badge grey">{{ $passenger->auth_provider }}</span></td>
                    <td>{{ $passenger->orders_count }}</td>
                    <td>
                        <span class="badge {{ $passenger->status === 'active' ? 'green' : 'red' }}">{{ $passenger->status }}</span>
                    </td>
                    <td>
                        <div class="inline">
                            <form method="POST" action="{{ route('admin.passengers.status', $passenger) }}" class="inline">
                                @csrf
                                @method('PATCH')
                                <select name="status">
                                    <option value="active" @selected($passenger->status === 'active')>active</option>
                                    <option value="suspended" @selected($passenger->status === 'suspended')>suspended</option>
                                </select>
                                <button class="btn small" type="submit">Simpan</button>
                            </form>
                            <form method="POST" action="{{ route('admin.passengers.destroy', $passenger) }}" class="inline" onsubmit="return confirm('Hapus pengguna {{ $passenger->name }}?')">
                                @csrf
                                @method('DELETE')
                                <button class="btn small danger" type="submit">Hapus</button>
                            </form>
                        </div>
                    </td>
                </tr>
            @empty
                <tr><td colspan="7" class="empty">Tidak ada pengguna.</td></tr>
            @endforelse
            </tbody>
        </table>

        {{ $passengers->links('admin.pagination') }}
    </div>
@endsection
