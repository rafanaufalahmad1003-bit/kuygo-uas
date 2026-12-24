@extends('admin.layout')

@section('title', 'Driver')
@section('subtitle', 'Kelola data driver, kendaraan, dan verifikasi dokumen')

@section('content')
    <div class="panel">
        <form method="GET" class="filters">
            <input type="text" name="q" value="{{ request('q') }}" placeholder="Cari nama, email, atau plat nomor">
            <select name="status">
                <option value="">Semua status</option>
                <option value="pending" @selected(request('status') === 'pending')>Pending</option>
                <option value="approved" @selected(request('status') === 'approved')>Approved</option>
                <option value="suspended" @selected(request('status') === 'suspended')>Suspended</option>
            </select>
            <button class="btn primary" type="submit">Cari</button>
            <a class="btn ghost" href="{{ route('admin.drivers.index') }}">Reset</a>
        </form>

        <table>
            <thead>
            <tr>
                <th>ID</th>
                <th>Driver</th>
                <th>Kendaraan</th>
                <th>Dokumen</th>
                <th>Online / Rating</th>
                <th>Lokasi GPS</th>
                <th>Status</th>
                <th>Aksi</th>
            </tr>
            </thead>
            <tbody>
            @forelse ($drivers as $driver)
                <tr>
                    <td>#{{ $driver->id }}</td>
                    <td>
                        <strong>{{ $driver->name }}</strong>
                        <br><small>{{ $driver->email }}</small>
                        <br><small>{{ $driver->phone ?: '-' }}</small>
                    </td>
                    <td>
                        {{ $driver->vehicle_category }} · {{ $driver->vehicle_brand ?: '-' }}
                        <br><small>Plat: {{ $driver->plate_number ?: '-' }}</small>
                    </td>
                    <td>
                        @if ($driver->vehicle_photo_url)
                            <a href="{{ $driver->vehicle_photo_url }}" target="_blank">Kendaraan</a> ·
                        @endif
                        @if ($driver->stnk_photo_url)
                            <a href="{{ $driver->stnk_photo_url }}" target="_blank">STNK</a> ·
                        @endif
                        @if ($driver->sim_photo_url)
                            <a href="{{ $driver->sim_photo_url }}" target="_blank">SIM</a>
                        @endif
                        @if (!$driver->vehicle_photo_url && !$driver->stnk_photo_url && !$driver->sim_photo_url)
                            <small>-</small>
                        @endif
                        <br><small>STNK: {{ $driver->stnk_number ?: '-' }}</small>
                        <br><small>SIM: {{ $driver->sim_number ?: '-' }}</small>
                    </td>
                    <td>
                        <span class="badge {{ $driver->is_online ? 'green' : 'grey' }}">{{ $driver->is_online ? 'online' : 'offline' }}</span>
                        <br><small>★ {{ $driver->rating }}</small>
                    </td>
                    <td>
                        @if ($driver->latitude !== null && $driver->longitude !== null)
                            <a href="https://www.google.com/maps?q={{ $driver->latitude }},{{ $driver->longitude }}" target="_blank" rel="noopener">
                                {{ number_format($driver->latitude, 5) }}, {{ number_format($driver->longitude, 5) }}
                            </a>
                        @else
                            <small>-</small>
                        @endif
                    </td>
                    <td>
                        <span class="badge {{ $driver->status === 'approved' ? 'green' : ($driver->status === 'pending' ? 'amber' : 'red') }}">{{ $driver->status }}</span>
                    </td>
                    <td>
                        <div class="inline">
                            <form method="POST" action="{{ route('admin.drivers.status', $driver) }}" class="inline">
                                @csrf
                                @method('PATCH')
                                <select name="status">
                                    <option value="pending" @selected($driver->status === 'pending')>pending</option>
                                    <option value="approved" @selected($driver->status === 'approved')>approved</option>
                                    <option value="suspended" @selected($driver->status === 'suspended')>suspended</option>
                                </select>
                                <button class="btn small" type="submit">Simpan</button>
                            </form>
                            <form method="POST" action="{{ route('admin.drivers.destroy', $driver) }}" class="inline" onsubmit="return confirm('Hapus driver {{ $driver->name }}?')">
                                @csrf
                                @method('DELETE')
                                <button class="btn small danger" type="submit">Hapus</button>
                            </form>
                        </div>
                    </td>
                </tr>
            @empty
                <tr><td colspan="8" class="empty">Tidak ada driver.</td></tr>
            @endforelse
            </tbody>
        </table>

        {{ $drivers->links('admin.pagination') }}
    </div>
@endsection
