declare @Input varchar(max) =
'MMMSXXMASM
MSAMXMSMSA
AMXSXMAAMM
MSAMASMSMX
XMASAMXAMM
XXAMMXXAMA
SMSMSASXSS
SAXAMASAAA
MAMMMXMMMM
MXMXAXMASX'

drop table if exists #Input

select r.ordinal Y, c.[value] X, substring(r.[value], c.[value], 1) Val
into #Input
from string_split(replace(@Input, char(10), ''), char(13), 1) r
	cross apply generate_series(cast(1 as int), cast(len(r.[value]) as int)) c

;with i as
	(select *
		from #Input i
		where i.Val = 'X'
			and exists (select *
						from #Input i1
						where i1.Y = i.Y
							and i1.X = i.X + 1
							and i1.Val = 'M'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y
							and i1.X = i.X + 2
							and i1.Val = 'A'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y
							and i1.X = i.X + 3
							and i1.Val = 'S'
						)
		union all
		select *
		from #Input i
		where i.Val = 'X'
			and exists (select *
						from #Input i1
						where i1.Y = i.Y
							and i1.X = i.X - 1
							and i1.Val = 'M'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y
							and i1.X = i.X - 2
							and i1.Val = 'A'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y
							and i1.X = i.X - 3
							and i1.Val = 'S'
						)
		union all
		select *
		from #Input i
		where i.Val = 'X'
			and exists (select *
						from #Input i1
						where i1.Y = i.Y + 1
							and i1.X = i.X
							and i1.Val = 'M'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y + 2
							and i1.X = i.X
							and i1.Val = 'A'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y + 3
							and i1.X = i.X
							and i1.Val = 'S'
						)
		union all
		select *
		from #Input i
		where i.Val = 'X'
			and exists (select *
						from #Input i1
						where i1.Y = i.Y - 1
							and i1.X = i.X
							and i1.Val = 'M'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y - 2
							and i1.X = i.X
							and i1.Val = 'A'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y - 3
							and i1.X = i.X
							and i1.Val = 'S'
						)
		union all
		select *
		from #Input i
		where i.Val = 'X'
			and exists (select *
						from #Input i1
						where i1.Y = i.Y + 1
							and i1.X = i.X + 1
							and i1.Val = 'M'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y + 2
							and i1.X = i.X + 2
							and i1.Val = 'A'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y + 3
							and i1.X = i.X + 3
							and i1.Val = 'S'
						)
		union all
		select *
		from #Input i
		where i.Val = 'X'
			and exists (select *
						from #Input i1
						where i1.Y = i.Y - 1
							and i1.X = i.X + 1
							and i1.Val = 'M'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y - 2
							and i1.X = i.X + 2
							and i1.Val = 'A'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y - 3
							and i1.X = i.X + 3
							and i1.Val = 'S'
						)
		union all
		select *
		from #Input i
		where i.Val = 'X'
			and exists (select *
						from #Input i1
						where i1.Y = i.Y - 1
							and i1.X = i.X - 1
							and i1.Val = 'M'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y - 2
							and i1.X = i.X - 2
							and i1.Val = 'A'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y - 3
							and i1.X = i.X - 3
							and i1.Val = 'S'
						)
		union all
		select *
		from #Input i
		where i.Val = 'X'
			and exists (select *
						from #Input i1
						where i1.Y = i.Y + 1
							and i1.X = i.X - 1
							and i1.Val = 'M'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y + 2
							and i1.X = i.X - 2
							and i1.Val = 'A'
						)
			and exists (select *
						from #Input i1
						where i1.Y = i.Y + 3
							and i1.X = i.X - 3
							and i1.Val = 'S'
						)
	)
select count(*) Answer1
from i

;with i as
	(select *
		from #Input i
		where i.Val = 'A'
			and (
					(
						exists (select *
									from #Input i1
									where i1.Y = i.Y - 1
										and i1.X = i.X - 1
										and i1.Val = 'M'
									)
						and exists (select *
									from #Input i1
									where i1.Y = i.Y + 1
										and i1.X = i.X + 1
										and i1.Val = 'S'
									)
					)
					or
					(
						exists (select *
									from #Input i1
									where i1.Y = i.Y - 1
										and i1.X = i.X - 1
										and i1.Val = 'S'
									)
						and exists (select *
									from #Input i1
									where i1.Y = i.Y + 1
										and i1.X = i.X + 1
										and i1.Val = 'M'
									)
					)
				)
			and
				(
					(
						exists (select *
									from #Input i1
									where i1.Y = i.Y - 1
										and i1.X = i.X + 1
										and i1.Val = 'M'
									)
						and exists (select *
									from #Input i1
									where i1.Y = i.Y + 1
										and i1.X = i.X - 1
										and i1.Val = 'S'
									)
					)
					or
					(
						exists (select *
									from #Input i1
									where i1.Y = i.Y - 1
										and i1.X = i.X + 1
										and i1.Val = 'S'
									)
						and exists (select *
									from #Input i1
									where i1.Y = i.Y + 1
										and i1.X = i.X - 1
										and i1.Val = 'M'
									)
					)
				)
	)
select count(*) Answer2
from i