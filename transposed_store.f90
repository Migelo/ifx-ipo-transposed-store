! Every element of x(n, 2) is set to 1, so both column sums must equal n.
subroutine fill(n)
    implicit none
    integer, intent(in) :: n
    integer, allocatable :: x(:, :)
    integer :: y(2), i

    allocate (x(n, 2))
    do i = 1, n
        x(i, :) = 1
    end do
    y = 1

    print *, sum(x(:, 1)), sum(x(:, 2)), n, y(1)
end subroutine fill

program transposed_store
    implicit none
    integer :: n
    character(len=16) :: arg

    call get_command_argument(1, arg)
    read (arg, *) n
    call fill(n)
end program transposed_store
