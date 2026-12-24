<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Driver;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DriverController extends Controller
{
    public function index(Request $request): View
    {
        $query = Driver::query()->withCount('orders')->latest();

        if ($q = trim((string) $request->query('q', ''))) {
            $query->where(function ($sub) use ($q) {
                $sub->where('name', 'like', "%{$q}%")
                    ->orWhere('email', 'like', "%{$q}%")
                    ->orWhere('plate_number', 'like', "%{$q}%");
            });
        }

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        $drivers = $query->paginate(15)->withQueryString();

        return view('admin.drivers.index', compact('drivers'));
    }

    public function updateStatus(Request $request, Driver $driver): RedirectResponse
    {
        $data = $request->validate([
            'status' => ['required', 'in:pending,approved,suspended'],
        ]);

        $driver->update($data);

        return back()->with('success', "Status driver {$driver->name} diubah menjadi {$driver->status}.");
    }

    public function destroy(Driver $driver): RedirectResponse
    {
        $name = $driver->name;
        $driver->delete();

        return back()->with('success', "Driver {$name} dihapus.");
    }
}
