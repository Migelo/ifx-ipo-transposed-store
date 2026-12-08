! Compiles with -O3; "ifx -O3 -ipo -c ipo_ice.f90" ends in internal compiler error #5633.
! Reduced automatically, so the empty subroutines and unused declarations are what is left over:
! removing any of the remaining blocks made the error disappear.
module kinds_mod
use iso_fortran_env, only: real32, real64
integer, parameter :: dp = real64, sp = real32, unused_code = 1
end module kinds_mod
module sizes_mod
integer, parameter :: NC2 = 2, NC3 = 3
end module sizes_mod
module work_mod
use kinds_mod, only: dp, sp
use sizes_mod, only: NC2, NC3
integer, parameter :: MAXK = 8
abstract interface
    subroutine kernel_if( &
        n, r1, r2, a1, a2, a3, &
        b1, b2, b3, b4, b5, k1, k2)
        import :: sp
        integer, intent(in) :: n
        real(sp), intent(in) :: r1, r2
        real(sp), intent(in) :: a1(n), a2(n), a3(n)
        real(sp), intent(inout) :: b1(n), b3(n), b4(n), b5(n)
        integer, intent(inout) :: k1(n)
        real(sp), intent(inout) :: b2(n)
        integer, intent(inout) :: k2(n)
    end subroutine kernel_if
end interface
type :: entry_t
    procedure(kernel_if), pointer, nopass :: run => null()
end type entry_t
type(entry_t) :: table(MAXK)
contains
subroutine empty1( &
    n, r1, r2, a1, a2, a3, &
    b1, b2, b3, b4, b5, k1, k2)
end subroutine empty1
subroutine empty2( &
    n, r1, r2, a1, a2, a3, &
    b1, b2, b3, b4, b5, k1, k2)
    do ii = 1, n
    end do
end subroutine empty2
subroutine empty3( &
    n, r1, r2, a1, a2, a3, &
    b1, b2, b3, b4, b5, k1, k2)
    do ii = 1, n
    end do
end subroutine empty3
subroutine empty4( &
    n, r1, r2, a1, a2, a3, &
    b1, b2, b3, b4, b5, k1, k2)
    do ii = 1, n
    end do
end subroutine empty4
subroutine empty5()
end subroutine empty5
subroutine empty6(name)
end subroutine empty6
subroutine empty7(nlocal)
end subroutine empty7
subroutine work(n, res)
    real(dp), intent(out) :: res(:)
    integer, parameter :: NPASS = 9
    real(sp), allocatable :: x(:, :), v(:, :), w(:, :)
    integer, allocatable :: k(:, :)
    real(dp) :: acc(size(res))
    integer :: ii, ipass, j, iv
    real(sp) :: half
    integer, intent(in) :: n
    half = 0.5
    iv = 1
    allocate (x(n, NC2), k(n, NC2), v(n, NC3), w(n, NC3))
    write (*, *) shape(x), shape(k)
    do ii = 1, n
        k(ii, :) = 1 + modulo(ii, 64)
    end do
    acc = huge(acc)
    do ipass = 0, NPASS
        do j = 1, size(res)
            call table(iv)%run( &
                n, half, half, w(:, 1), w(:, 2), w(:, 3), &
                x(:, 1), x(:, 2), v(:, 1), v(:, 2), v(:, 3), k(:, 1), k(:, 2))
        end do
    end do
end subroutine work
end module work_mod
program p
end program p
