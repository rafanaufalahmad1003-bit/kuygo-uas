@extends('admin.layout')

@section('title', 'Pembayaran')
@section('subtitle', 'Riwayat transaksi pembayaran perjalanan KuyGo')

@section('content')
    <div class="panel">
        <div style="margin-bottom: 14px;">
            <strong>Total pembayaran lunas:</strong>
            Rp {{ number_format($totalPaid, 0, ',', '.') }}
        </div>

        <form method="GET" class="filters">
            <input type="text" name="q" value="{{ request('q') }}" placeholder="Cari kode order atau metode">
            <select name="status">
                <option value="">Semua status</option>
                @foreach (['pending', 'paid', 'failed'] as $status)
                    <option value="{{ $status }}" @selected(request('status') === $status)>{{ $status }}</option>
                @endforeach
            </select>
            <button class="btn primary" type="submit">Cari</button>
            <a class="btn ghost" href="{{ route('admin.payments.index') }}">Reset</a>
        </form>

        <table>
            <thead>
            <tr>
                <th>ID</th>
                <th>Order</th>
                <th>Penumpang</th>
                <th>Driver</th>
                <th>Metode</th>
                <th>Jumlah</th>
                <th>Status</th>
                <th>Waktu</th>
            </tr>
            </thead>
            <tbody>
            @forelse ($payments as $payment)
                <tr>
                    <td>#{{ $payment->id }}</td>
                    <td>
                        <strong>{{ $payment->order->order_code ?? '-' }}</strong>
                        <br><small>{{ $payment->order->pickup_address ?? '' }} → {{ $payment->order->destination_address ?? '' }}</small>
                    </td>
                    <td>{{ $payment->order->passenger->name ?? '-' }}</td>
                    <td>{{ $payment->order->driver->name ?? '-' }}</td>
                    <td>{{ $payment->method }}</td>
                    <td>Rp {{ number_format($payment->amount, 0, ',', '.') }}</td>
                    <td>
                        <span class="badge {{ $payment->status === 'paid' ? 'green' : ($payment->status === 'failed' ? 'red' : 'amber') }}">{{ $payment->status }}</span>
                    </td>
                    <td>
                        {{ $payment->paid_at ? $payment->paid_at->format('d/m/Y H:i') : '-' }}
                        <br><small>Dibuat {{ $payment->created_at?->format('d/m/Y H:i') }}</small>
                    </td>
                </tr>
            @empty
                <tr><td colspan="8" class="empty">Tidak ada pembayaran.</td></tr>
            @endforelse
            </tbody>
        </table>

        {{ $payments->links('admin.pagination') }}
    </div>
@endsection
