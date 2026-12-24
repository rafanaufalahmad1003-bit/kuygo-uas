@extends('admin.layout')

@section('title', 'Pesanan')
@section('subtitle', 'Kelola semua order perjalanan KuyGo')

@section('content')
    <div class="panel">
        <form method="GET" class="filters">
            <input type="text" name="q" value="{{ request('q') }}" placeholder="Cari kode, jemput, atau tujuan">
            <select name="status">
                <option value="">Semua status</option>
                @foreach (['pending', 'accepted', 'on_trip', 'completed', 'cancelled'] as $status)
                    <option value="{{ $status }}" @selected(request('status') === $status)>{{ $status }}</option>
                @endforeach
            </select>
            <select name="payment_status">
                <option value="">Semua pembayaran</option>
                @foreach (['unpaid', 'paid', 'refunded'] as $ps)
                    <option value="{{ $ps }}" @selected(request('payment_status') === $ps)>{{ $ps }}</option>
                @endforeach
            </select>
            <button class="btn primary" type="submit">Cari</button>
            <a class="btn ghost" href="{{ route('admin.orders.index') }}">Reset</a>
        </form>

        <table>
            <thead>
            <tr>
                <th>Kode</th>
                <th>Penumpang</th>
                <th>Driver</th>
                <th>Rute</th>
                <th>Tarif</th>
                <th>Pembayaran</th>
                <th>Status</th>
                <th>Aksi</th>
            </tr>
            </thead>
            <tbody>
            @forelse ($orders as $order)
                <tr>
                    <td>
                        <strong>{{ $order->order_code }}</strong>
                        <br><small>{{ optional($order->ordered_at ?? $order->created_at)->format('d/m/Y H:i') }}</small>
                    </td>
                    <td>{{ $order->passenger->name ?? '-' }}</td>
                    <td>{{ $order->driver->name ?? '-' }}</td>
                    <td>
                        {{ $order->pickup_address }}
                        <br><small>→ {{ $order->destination_address }}</small>
                        <br><small>{{ $order->ride_type ? $order->ride_type.' · ' : '' }}{{ $order->distance_km }} km · {{ $order->duration_minutes }} menit</small>
                    </td>
                    <td>Rp {{ number_format($order->fare, 0, ',', '.') }}</td>
                    <td>
                        <span class="badge {{ $order->payment_status === 'paid' ? 'green' : ($order->payment_status === 'refunded' ? 'grey' : 'amber') }}">{{ $order->payment_status }}</span>
                        <br><small>{{ $order->payment_method ?: '-' }}</small>
                    </td>
                    <td>
                        <span class="badge {{ $order->status === 'completed' ? 'green' : ($order->status === 'cancelled' ? 'red' : 'blue') }}">{{ $order->status }}</span>
                    </td>
                    <td>
                        <div class="inline">
                            <form method="POST" action="{{ route('admin.orders.status', $order) }}" class="inline">
                                @csrf
                                @method('PATCH')
                                <select name="status">
                                    @foreach (['pending', 'accepted', 'on_trip', 'completed', 'cancelled'] as $s)
                                        <option value="{{ $s }}" @selected($order->status === $s)>{{ $s }}</option>
                                    @endforeach
                                </select>
                                <button class="btn small" type="submit">Simpan</button>
                            </form>
                            <form method="POST" action="{{ route('admin.orders.destroy', $order) }}" class="inline" onsubmit="return confirm('Hapus order {{ $order->order_code }}?')">
                                @csrf
                                @method('DELETE')
                                <button class="btn small danger" type="submit">Hapus</button>
                            </form>
                        </div>
                    </td>
                </tr>
            @empty
                <tr><td colspan="8" class="empty">Tidak ada pesanan.</td></tr>
            @endforelse
            </tbody>
        </table>

        {{ $orders->links('admin.pagination') }}
    </div>
@endsection
