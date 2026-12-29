@extends('admin.layout')

@section('title', 'Perjalanan Driver')
@section('subtitle', 'Pantau perjalanan driver dari mulai perjalanan, di perjalanan, selesai, hingga dibatalkan')

@section('content')
    <div class="cards">
        <div class="card">
            <div class="label">Mulai Perjalanan</div>
            <div class="value">{{ $statusCounts['accepted'] ?? 0 }}</div>
            <div class="hint">Driver menuju titik jemput</div>
        </div>
        <div class="card">
            <div class="label">Di Perjalanan</div>
            <div class="value">{{ ($statusCounts['on_trip'] ?? 0) + ($statusCounts['arrived'] ?? 0) }}</div>
            <div class="hint">{{ $statusCounts['on_trip'] ?? 0 }} mengantar · {{ $statusCounts['arrived'] ?? 0 }} sampai</div>
        </div>
        <div class="card">
            <div class="label">Selesai</div>
            <div class="value" style="color: var(--green);">{{ $statusCounts['completed'] ?? 0 }}</div>
            <div class="hint">Perjalanan tuntas</div>
        </div>
        <div class="card">
            <div class="label">Dibatalkan</div>
            <div class="value" style="color: var(--red);">{{ $statusCounts['cancelled'] ?? 0 }}</div>
            <div class="hint">Order dibatalkan</div>
        </div>
    </div>

    <div class="panel">
        <div class="trip-tabs">
            <a href="{{ route('admin.trips.index', request()->except('status', 'page')) }}"
               class="trip-tab {{ !request('status') ? 'active' : '' }}">
                Semua <span class="count">{{ $statusCounts->sum() }}</span>
            </a>
            @foreach (\App\Models\Order::STATUS_META as $key => $meta)
                <a href="{{ route('admin.trips.index', array_merge(request()->except('page'), ['status' => $key])) }}"
                   class="trip-tab {{ request('status') === $key ? 'active' : '' }}">
                    {{ $meta['label'] }} <span class="count">{{ $statusCounts[$key] ?? 0 }}</span>
                </a>
            @endforeach
        </div>

        <form method="GET" class="filters">
            @if (request('status'))
                <input type="hidden" name="status" value="{{ request('status') }}">
            @endif
            <input type="text" name="q" value="{{ request('q') }}" placeholder="Cari kode, driver, penumpang, rute">
            <select name="driver_id">
                <option value="">Semua driver</option>
                @foreach ($drivers as $driver)
                    <option value="{{ $driver->id }}" @selected((string) request('driver_id') === (string) $driver->id)>
                        {{ $driver->name }} ({{ $driver->plate_number ?: '-' }})
                    </option>
                @endforeach
            </select>
            <button class="btn primary" type="submit">Filter</button>
            <a class="btn ghost" href="{{ route('admin.trips.index') }}">Reset</a>
        </form>

        <table>
            <thead>
            <tr>
                <th>Kode &amp; Waktu</th>
                <th>Driver</th>
                <th>Penumpang</th>
                <th>Rute Perjalanan</th>
                <th>Tarif &amp; Bayar</th>
                <th>Status Perjalanan</th>
                <th>Aksi</th>
            </tr>
            </thead>
            <tbody>
            @forelse ($trips as $trip)
                <tr>
                    <td>
                        <strong>{{ $trip->order_code }}</strong>
                        <br><small>{{ optional($trip->ordered_at ?? $trip->created_at)->format('d/m/Y H:i') }}</small>
                    </td>
                    <td>
                        @if ($trip->driver)
                            <strong>{{ $trip->driver->name }}</strong>
                            <br><small>{{ $trip->driver->vehicle_brand ?: $trip->driver->vehicle_category }} · {{ $trip->driver->plate_number ?: '-' }}</small>
                            <br><small>{{ $trip->driver->phone ?: '-' }}</small>
                        @else
                            <small>Belum ada driver</small>
                        @endif
                    </td>
                    <td>
                        {{ $trip->passenger->name ?? '-' }}
                        @if ($trip->passenger?->phone)
                            <br><small>{{ $trip->passenger->phone }}</small>
                        @endif
                    </td>
                    <td>
                        {{ $trip->pickup_address }}
                        <br><small>→ {{ $trip->destination_address }}</small>
                        <br><small>{{ $trip->ride_type ? $trip->ride_type.' · ' : '' }}{{ $trip->distance_km }} km · {{ $trip->duration_minutes }} menit</small>
                    </td>
                    <td>
                        <strong>Rp {{ number_format($trip->fare, 0, ',', '.') }}</strong>
                        <br>
                        <span class="badge {{ $trip->payment_status === 'paid' ? 'green' : ($trip->payment_status === 'refunded' ? 'grey' : 'amber') }}">
                            {{ $trip->payment_status === 'paid' ? 'Lunas' : ($trip->payment_status === 'refunded' ? 'Refund' : 'Belum Bayar') }}
                        </span>
                        <small>{{ $trip->payment_method ?: '' }}</small>
                    </td>
                    <td>
                        <span class="badge {{ $trip->statusBadge() }}">{{ $trip->statusLabel() }}</span>
                    </td>
                    <td>
                        <form method="POST" action="{{ route('admin.orders.status', $trip) }}" class="inline">
                            @csrf
                            @method('PATCH')
                            <select name="status">
                                @foreach (\App\Models\Order::STATUS_META as $s => $meta)
                                    <option value="{{ $s }}" @selected($trip->status === $s)>{{ $meta['label'] }}</option>
                                @endforeach
                            </select>
                            <button class="btn small" type="submit">Ubah</button>
                        </form>
                    </td>
                </tr>
            @empty
                <tr><td colspan="7" class="empty">Tidak ada data perjalanan.</td></tr>
            @endforelse
            </tbody>
        </table>

        {{ $trips->links('admin.pagination') }}
    </div>
@endsection
